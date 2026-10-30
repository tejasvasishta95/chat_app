import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// One row on the permissions screen.
class PermissionItem {
  final String title;
  final String description;
  final IconData icon;

  /// Must be granted for this item to count as "Allowed".
  final List<Permission> permissions;

  /// Also asked for, but not checked (only exist on newer Android versions).
  final List<Permission> extra;

  /// Required for offline mode (false = optional).
  final bool required;

  const PermissionItem({
    required this.title,
    required this.description,
    required this.icon,
    required this.permissions,
    this.extra = const [],
    this.required = true,
  });
}

enum PermissionState { granted, denied, blocked }

/// Checks and requests the Android permissions Prism needs.
class PermissionService {
  PermissionService._();

  static final nearby = PermissionItem(
    title: 'Nearby devices',
    description:
        'Uses Bluetooth to find and connect to Prism users near you, so you can chat without internet.',
    icon: Icons.bluetooth,
    permissions: [
      Permission.bluetoothScan,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
    ],
    extra: [Permission.nearbyWifiDevices],
  );

  static final location = PermissionItem(
    title: 'Location',
    description:
        'Android needs this to discover nearby phones. Prism never tracks or shares where you are.',
    icon: Icons.location_on_outlined,
    permissions: [Permission.locationWhenInUse],
  );

  static final notifications = PermissionItem(
    title: 'Notifications',
    description: 'Lets Prism tell you when a new message arrives.',
    icon: Icons.notifications_outlined,
    permissions: [Permission.notification],
    required: false,
  );

  static final items = [nearby, location, notifications];

  static Future<PermissionState> stateOf(PermissionItem item) async {
    var result = PermissionState.granted;
    for (final p in item.permissions) {
      final s = await p.status;
      if (s.isPermanentlyDenied) return PermissionState.blocked;
      if (!s.isGranted && !s.isLimited) result = PermissionState.denied;
    }
    return result;
  }

  static Future<void> request(PermissionItem item) async {
    await [...item.permissions, ...item.extra].request();
  }

  /// True when everything offline mode needs has been allowed.
  static Future<bool> offlineReady() async {
    for (final item in items.where((i) => i.required)) {
      if (await stateOf(item) != PermissionState.granted) return false;
    }
    return true;
  }

  static Future<void> openSettings() => openAppSettings();
}
