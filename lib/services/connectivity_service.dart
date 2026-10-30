import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Tells the app whether the phone can actually reach the internet,
/// and updates when that changes.
///
/// Two checks:
///  1. Android says a network (Wi-Fi, mobile data...) is connected, and
///  2. a quick internet test (DNS lookup) really succeeds.
/// Being connected to Wi-Fi without working internet counts as offline.
///
/// Screens listen to [isOnline] to show "Online" or "Offline · Mesh".
/// Later, the message sender can use it to choose internet or Bluetooth.
class ConnectivityService {
  ConnectivityService._();
  static final ConnectivityService instance = ConnectivityService._();

  final ValueNotifier<bool> isOnline = ValueNotifier<bool>(true);

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _timer;
  int _checkNumber = 0;

  /// Called once in main(). Returns immediately; the first check runs
  /// in the background so the app opens without waiting.
  Future<void> init() async {
    final connectivity = Connectivity();
    _subscription ??= connectivity.onConnectivityChanged.listen(_check);
    _timer ??= Timer.periodic(const Duration(seconds: 10), (_) => recheck());
    unawaited(recheck());
  }

  /// Run a fresh check now.
  Future<void> recheck() async {
    try {
      await _check(await Connectivity().checkConnectivity());
    } catch (e) {
      debugPrint('Prism connectivity: check failed ($e)');
    }
  }

  Future<void> _check(List<ConnectivityResult> results) async {
    final myNumber = ++_checkNumber;

    final hasNetwork = results.any((r) =>
        r != ConnectivityResult.none && r != ConnectivityResult.bluetooth);
    final reachable = hasNetwork && await _canReachInternet();

    // Ignore this result if a newer check started meanwhile.
    if (myNumber != _checkNumber) return;

    debugPrint('Prism connectivity: network=$results, '
        'internet reachable=$reachable');
    isOnline.value = reachable;
  }

  static Future<bool> _canReachInternet() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
