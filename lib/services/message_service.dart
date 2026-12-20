import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../data/local_db.dart';
import '../models/chat.dart';
import '../models/message.dart';
import 'auth_service.dart';
import 'connectivity_service.dart';
import 'transports/internet_transport.dart';
import 'transports/mesh_transport.dart';
import 'transports/message_transport.dart';

/// The ONE place the screens use for messages.
///
///   Screens ──► MessageService ──► LocalDb (saved first, always)
///                     │
///                     ├──► InternetTransport  (backend team)
///                     └──► MeshTransport      (Bluetooth team)
///
/// Screens never talk to Firebase or Bluetooth directly, so the backend
/// and Bluetooth teams only fill in the transports.
class MessageService {
  MessageService._();
  static final MessageService instance = MessageService._();

  final InternetTransport internet = InternetTransport();
  final MeshTransport mesh = MeshTransport();

  /// Emits a chat ID whenever that chat's messages or the chat list change.
  /// Screens listen to this to refresh.
  Stream<String> get changes => _changes.stream;
  final _changes = StreamController<String>.broadcast();

  String? _startedFor;

  /// My user ID (Firebase uid later).
  String get myId => AuthService.instance.currentUser?.uid ?? 'me';

  /// Call after login (and at app start if already logged in).
  Future<void> start() async {
    final me = AuthService.instance.currentUser;
    if (me == null || _startedFor == me.uid) return;
    _startedFor = me.uid;

    // Open this account's own database first.
    await LocalDb.instance.openFor(me.uid);
    await LocalDb.instance.claimLegacyMessages(me.uid);
    for (final t in _transports(online: true)) {
      try {
        await t.start();
      } catch (e) {
        debugPrint('Prism messages: ${t.route} failed to start ($e)');
      }
    }
    ConnectivityService.instance.isOnline.addListener(_onConnectivityChanged);
    unawaited(retryPending());
    unawaited(_syncMeshMessages());
  }

  /// Call on logout.
  Future<void> stop() async {
    ConnectivityService.instance.isOnline
        .removeListener(_onConnectivityChanged);
    for (final t in _transports(online: true)) {
      await t.stop();
    }
    await LocalDb.instance.close();
    _startedFor = null;
  }

  // ───────────────────────── Chats ─────────────────────────

  /// Opens (or creates) the chat with another user.
  /// [peerId] is the other person's user ID.
  Future<Chat> startChat({required String peerId, required String name}) async {
    final id = Chat.idFor(myId, peerId);
    final existing = await LocalDb.instance.getChat(id);
    if (existing != null) return existing;

    final chat = Chat(
      id: id,
      peerId: peerId,
      name: name,
      lastMessage: '',
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await LocalDb.instance.addChat(chat);
    _changes.add(chat.id);
    return chat;
  }

  /// Deletes the chat and its messages from this phone (like WhatsApp's
  /// "Delete chat"). The contact stays; a new message recreates the chat.
  Future<void> deleteChat(String chatId) async {
    await LocalDb.instance.deleteChat(chatId);
    _changes.add(chatId);
  }

  // ──────────────────────── Sending ────────────────────────

  /// Save the message on the phone first (shows 🕒 immediately),
  /// then try to deliver it in the background.
  Future<Message> send(Chat chat, String text) async {
    final message = Message(
      id: const Uuid().v4(),
      chatId: chat.id,
      senderId: myId,
      receiverId: chat.peerId,
      body: text,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await LocalDb.instance.insertMessage(message);
    _changes.add(chat.id);
    unawaited(_deliver(message));
    return message;
  }

  /// Online → internet first, then mesh. Offline → mesh first.
  List<MessageTransport> _transports({required bool online}) =>
      online ? [internet, mesh] : [mesh, internet];

  Future<void> _deliver(Message message) async {
    final online = ConnectivityService.instance.isOnline.value;
    for (final t in _transports(online: online)) {
      try {
        if (await t.isAvailable() && await t.send(message)) {
          await updateStatus(
            message.id,
            MessageStatus.sent,
            via: t.route,
            synced: t.route == DeliveryRoute.internet,
          );
          return;
        }
      } catch (e) {
        debugPrint('Prism messages: ${t.route} send failed ($e)');
      }
    }
    // No route right now: stays pending (🕒) and is retried later.
  }

  /// Try again to send everything still pending.
  /// Called at start, when internet returns, and by the mesh when a
  /// new phone connects.
  Future<void> retryPending() async {
    final pending = await LocalDb.instance.getPendingFrom(myId);
    for (final m in pending) {
      await _deliver(m);
    }
  }

  void _onConnectivityChanged() {
    if (ConnectivityService.instance.isOnline.value) {
      unawaited(retryPending());
      unawaited(_syncMeshMessages());
    }
  }

  /// Messages I sent only over Bluetooth: also send them through Firebase
  /// once online, in case the mesh never reached the other person.
  /// (The receiver ignores duplicates by message ID.)
  Future<void> _syncMeshMessages() async {
    final unsynced = await LocalDb.instance.getUnsynced();
    for (final m in unsynced) {
      if (m.senderId != myId || m.status == MessageStatus.pending) continue;
      try {
        if (await internet.isAvailable() && await internet.send(m)) {
          await LocalDb.instance.updateMessage(m.id, synced: true);
        }
      } catch (e) {
        debugPrint('Prism messages: sync failed ($e)');
      }
    }
  }

  // ─────────────── Called by the transports ───────────────

  /// A message arrived (from the internet or the mesh).
  /// Duplicates (same ID) are ignored.
  Future<void> receive(Message message, {String? senderName}) async {
    if (await LocalDb.instance.hasMessage(message.id)) return;

    await LocalDb.instance.addChat(Chat(
      id: message.chatId,
      peerId: message.senderId,
      name: senderName ?? message.senderId,
      lastMessage: '',
      updatedAt: message.createdAt,
    ));
    await LocalDb.instance
        .insertMessage(message.copyWith(status: MessageStatus.delivered));
    _changes.add(message.chatId);
  }

  static int _rank(String s) => switch (s) {
        MessageStatus.sent => 1,
        MessageStatus.delivered => 2,
        MessageStatus.read => 3,
        _ => 0, // pending / failed
      };

  /// Update a message's ticks (e.g. ✓✓ delivered from a receipt).
  Future<void> updateStatus(String messageId, String status,
      {String? via, bool? synced}) async {
    final message = await LocalDb.instance.getMessage(messageId);
    if (message == null) return;
    // Never move backwards (e.g. a fast ✓✓ receipt, then a late ✓).
    if (_rank(status) < _rank(message.status)) return;
    await LocalDb.instance
        .updateMessage(messageId, status: status, via: via, synced: synced);
    _changes.add(message.chatId);
  }
}
