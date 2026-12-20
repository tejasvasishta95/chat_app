import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../models/message.dart';
import '../auth_service.dart';
import '../connectivity_service.dart';
import '../message_service.dart';
import 'message_transport.dart';

/// Sends and receives messages phone-to-phone with no internet, using
/// Google Nearby Connections (Bluetooth + Wi-Fi Direct).
///
/// Every phone advertises AND discovers, so nearby Prism phones connect
/// to each other automatically (P2P_CLUSTER = many-to-many mesh).
///
/// Mesh packet (JSON):
///   {k: 'msg', id, ttl, m: message.toJson(), n: senderName}
///   {k: 'ack', id, ttl, to: original sender uid}
///
/// For every packet:
///   • drop it if its ID was already seen
///   • message for me → save it, send an ACK back
///   • otherwise TTL − 1, forward it, and keep it to pass on to phones met
///     later (store-and-forward); if I have internet, also upload it to
///     the receiver's Firebase inbox (gateway)
///   • ACK for my message → ✓✓
class MeshTransport implements MessageTransport {
  /// Nearby Connections is built in, so this transport is on.
  static bool connected = true;

  /// How many Prism phones are connected right now (shown in the badge).
  static final ValueNotifier<int> nearbyCount = ValueNotifier<int>(0);

  static const _serviceId = 'com.tejas.prism.mesh';
  static const _ttl = 5; // max hops
  static const _maxStored = 200;

  final Nearby _nearby = Nearby();
  final Map<String, String> _peers = {}; // endpointId → user ID
  final Map<String, String> _names = {}; // endpointId → user ID (pending)
  final Set<String> _requested = {};
  final Set<String> _seen = {};
  final List<Map<String, dynamic>> _stored = [];
  Timer? _retryTimer;
  Timer? _watchdog;
  bool _running = false;
  String? _me;

  @override
  String get route => DeliveryRoute.mesh;

  @override
  Future<bool> isAvailable() async => connected && _peers.isNotEmpty;

  // ─────────────────────────── Start / stop ───────────────────────────

  @override
  Future<void> start() async {
    _me = AuthService.instance.currentUser?.uid;
    if (_me == null) return;
    _retryTimer?.cancel();
    if (!await _tryStart()) {
      // Permissions not granted yet (first launch): try again every 10 s.
      _retryTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
        if (await _tryStart()) _retryTimer?.cancel();
      });
    }
  }

  @override
  Future<void> stop() async {
    _retryTimer?.cancel();
    _retryTimer = null;
    _watchdog?.cancel();
    _watchdog = null;
    ConnectivityService.instance.isOnline.removeListener(_onNetworkChanged);
    try {
      await _nearby.stopAdvertising();
      await _nearby.stopDiscovery();
      await _nearby.stopAllEndpoints();
    } catch (_) {}
    _running = false;
    _peers.clear();
    _names.clear();
    _requested.clear();
    _stored.clear();
    nearbyCount.value = 0;
  }

  Future<bool> _hasPermissions() async {
    final needed = [
      Permission.locationWhenInUse,
      Permission.bluetoothScan,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
    ];
    for (final p in needed) {
      if (!(await p.status).isGranted) return false;
    }
    return true;
  }

  Future<bool> _tryStart() async {
    if (_running) return true;
    final me = _me;
    if (me == null) return false;
    if (!await _hasPermissions()) {
      debugPrint('Prism mesh: waiting for Bluetooth/location permissions');
      return false;
    }
    try {
      await _nearby.startAdvertising(
        me,
        Strategy.P2P_CLUSTER,
        onConnectionInitiated: (id, info) => _onConnectionInitiated(id, info),
        onConnectionResult: (id, status) => _onConnectionResult(id, status),
        onDisconnected: (id) => _onDisconnected(id),
        serviceId: _serviceId,
      );
      await _nearby.startDiscovery(
        me,
        Strategy.P2P_CLUSTER,
        onEndpointFound: (id, name, serviceId) => _onEndpointFound(id, name),
        onEndpointLost: (id) => debugPrint('Prism mesh: lost $id'),
        serviceId: _serviceId,
      );
      _running = true;
      debugPrint('Prism mesh: looking for nearby phones');
      // Watchdog: radios can drop the link (e.g. Wi-Fi turned off), so if
      // nobody is connected, search again every 15 s.
      _watchdog?.cancel();
      _watchdog = Timer.periodic(const Duration(seconds: 30), (_) {
        if (_peers.isEmpty && !_busy) unawaited(_restartSearch());
      });
      ConnectivityService.instance.isOnline.removeListener(_onNetworkChanged);
      ConnectivityService.instance.isOnline.addListener(_onNetworkChanged);
      return true;
    } catch (e) {
      debugPrint('Prism mesh: start failed ($e)');
      try {
        await _nearby.stopAdvertising();
        await _nearby.stopDiscovery();
      } catch (_) {}
      return false;
    }
  }

  bool _restarting = false;
  DateTime _lastActivity = DateTime.now();

  /// True while a connection is being set up (e.g. Bluetooth pairing):
  /// the watchdog must not interrupt it.
  bool get _busy =>
      _requested.isNotEmpty ||
      _names.isNotEmpty ||
      DateTime.now().difference(_lastActivity) < const Duration(seconds: 45);

  /// Stop and start advertising + discovery again (fresh search).
  Future<void> _restartSearch() async {
    if (_restarting || !_running) return;
    _restarting = true;
    try {
      debugPrint('Prism mesh: searching again');
      try {
        await _nearby.stopAdvertising();
        await _nearby.stopDiscovery();
      } catch (_) {}
      _requested.clear();
      _running = false;
      _watchdog?.cancel();
      if (!await _tryStart()) {
        _retryTimer?.cancel();
        _retryTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
          if (await _tryStart()) _retryTimer?.cancel();
        });
      }
    } finally {
      _restarting = false;
    }
  }

  /// Wi-Fi / internet changed: the radios may have reset, so search again
  /// shortly after.
  void _onNetworkChanged() {
    Timer(const Duration(seconds: 3), () {
      if (_peers.isEmpty && !_busy) unawaited(_restartSearch());
    });
  }

  // ─────────────────────────── Connections ───────────────────────────

  Future<void> _onEndpointFound(String id, String userId) async {
    final me = _me;
    if (me == null || userId == me) return;
    if (_peers.containsKey(id) || _requested.contains(id)) return;
    // Only the phone with the smaller ID asks, so both don't ask at once.
    if (me.compareTo(userId) > 0) return;
    _requested.add(id);
    _lastActivity = DateTime.now();
    debugPrint('Prism mesh: found $userId, connecting');
    try {
      await _nearby.requestConnection(
        me,
        id,
        onConnectionInitiated: (id, info) => _onConnectionInitiated(id, info),
        onConnectionResult: (id, status) => _onConnectionResult(id, status),
        onDisconnected: (id) => _onDisconnected(id),
      );
    } catch (e) {
      _requested.remove(id);
      debugPrint('Prism mesh: connect failed ($e)');
    }
  }

  Future<void> _onConnectionInitiated(String id, ConnectionInfo info) async {
    _names[id] = info.endpointName;
    _lastActivity = DateTime.now();
    try {
      await _nearby.acceptConnection(
        id,
        onPayLoadRecieved: (endpointId, payload) =>
            _onPayload(endpointId, payload),
      );
    } catch (e) {
      debugPrint('Prism mesh: accept failed ($e)');
    }
  }

  void _onConnectionResult(String id, Status status) {
    _requested.remove(id);
    _lastActivity = DateTime.now();
    if (status != Status.CONNECTED) {
      _names.remove(id);
      debugPrint('Prism mesh: connection to $id failed ($status)');
      return;
    }
    _peers[id] = _names[id] ?? id;
    nearbyCount.value = _peers.length;
    debugPrint('Prism mesh: connected to ${_peers[id]} '
        '(${_peers.length} nearby)');

    // Store-and-forward: pass on what I'm carrying, then send my waiting
    // messages.
    for (final packet in List.of(_stored)) {
      unawaited(_sendTo(id, packet));
    }
    unawaited(MessageService.instance.retryPending());
  }

  void _onDisconnected(String id) {
    _peers.remove(id);
    _names.remove(id);
    _requested.remove(id);
    nearbyCount.value = _peers.length;
    debugPrint('Prism mesh: disconnected $id (${_peers.length} nearby)');
    if (_peers.isEmpty) {
      Timer(const Duration(seconds: 2), () => unawaited(_restartSearch()));
    }
  }

  // ─────────────────────────── Sending ───────────────────────────

  @override
  Future<bool> send(Message message) async {
    if (_peers.isEmpty) return false;
    final packet = <String, dynamic>{
      'k': 'msg',
      'id': message.id,
      'ttl': _ttl,
      'm': message.toJson(),
      'n': AuthService.instance.currentUser?.name,
    };
    _seen.add('msg:${message.id}');
    _remember(packet);
    final sentTo = await _sendToAll(packet);
    debugPrint('Prism mesh: sent ${message.id} to $sentTo phone(s)');
    return sentTo > 0;
  }

  Future<int> _sendToAll(Map<String, dynamic> packet, {String? except}) async {
    var count = 0;
    for (final id in List.of(_peers.keys)) {
      if (id == except) continue;
      if (await _sendTo(id, packet)) count++;
    }
    return count;
  }

  Future<bool> _sendTo(String endpointId, Map<String, dynamic> packet) async {
    try {
      final bytes = Uint8List.fromList(utf8.encode(jsonEncode(packet)));
      await _nearby.sendBytesPayload(endpointId, bytes);
      return true;
    } catch (e) {
      debugPrint('Prism mesh: send to $endpointId failed ($e)');
      return false;
    }
  }

  void _remember(Map<String, dynamic> packet) {
    _stored.add(packet);
    if (_stored.length > _maxStored) _stored.removeAt(0);
  }

  // ─────────────────────────── Receiving ───────────────────────────

  Future<void> _onPayload(String from, Payload payload) async {
    final bytes = payload.bytes;
    if (payload.type != PayloadType.BYTES || bytes == null) return;
    try {
      final packet =
          Map<String, dynamic>.from(jsonDecode(utf8.decode(bytes)) as Map);
      await _handle(packet, from);
    } catch (e) {
      debugPrint('Prism mesh: bad packet ($e)');
    }
  }

  Future<void> _handle(Map<String, dynamic> packet, String from) async {
    final me = _me;
    final kind = packet['k'] as String?;
    final id = packet['id'] as String?;
    if (me == null || kind == null || id == null) return;
    if (!_seen.add('$kind:$id')) return; // already seen: drop

    if (kind == 'msg') {
      final message = Message.fromJson(
          Map<String, Object?>.from(packet['m'] as Map));
      final senderName = packet['n'] as String?;

      if (message.receiverId == me) {
        // For me: save it and send an ACK back through the mesh.
        await MessageService.instance.receive(
            message.copyWith(via: DeliveryRoute.mesh),
            senderName: senderName);
        debugPrint('Prism mesh: received $id');
        final ack = <String, dynamic>{
          'k': 'ack',
          'id': id,
          'ttl': _ttl,
          'to': message.senderId,
        };
        _seen.add('ack:$id');
        _remember(ack);
        await _sendToAll(ack);
        return;
      }
      if (message.senderId == me) return;

      // Not for me: I'm a relay. If I have internet, act as a gateway.
      if (ConnectivityService.instance.isOnline.value) {
        final ok = await MessageService.instance.internet
            .forwardAsGateway(message, senderName);
        if (ok) debugPrint('Prism mesh: gateway uploaded $id');
      }
      await _relay(packet, from);
      return;
    }

    if (kind == 'ack') {
      if (packet['to'] == me) {
        await MessageService.instance.updateStatus(
            id, MessageStatus.delivered,
            via: DeliveryRoute.mesh);
        debugPrint('Prism mesh: delivered $id');
        return;
      }
      await _relay(packet, from);
    }
  }

  /// TTL − 1, forward to everyone except the phone it came from, and keep
  /// it for phones met later.
  Future<void> _relay(Map<String, dynamic> packet, String from) async {
    final ttl = ((packet['ttl'] as num?) ?? 0).toInt() - 1;
    if (ttl <= 0) return;
    final next = Map<String, dynamic>.from(packet)..['ttl'] = ttl;
    _remember(next);
    final n = await _sendToAll(next, except: from);
    debugPrint('Prism mesh: relayed ${packet['k']} ${packet['id']} '
        'to $n phone(s), ttl $ttl');
  }
}
