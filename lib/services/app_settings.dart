import 'package:flutter/material.dart';

/// App-wide settings (theme, notifications, privacy, security toggles).
/// Kept in memory for now; can be saved to the phone or synced to the
/// backend later without changing the screens.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final AppSettings instance = AppSettings._();

  // Appearance
  ThemeMode themeMode = ThemeMode.light;

  // Notifications
  bool messageNotifications = true;
  bool notificationSound = true;
  bool popupNotifications = true;
  bool notificationPreview = true;

  // Privacy: 'Everyone', 'Contacts only' or 'Nobody'
  String onlineStatus = 'Everyone';
  String lastSeen = 'Everyone';
  String profilePhoto = 'Everyone';
  bool readReceipts = true;
  bool typingIndicator = true;

  // Security
  bool twoFactor = false;
  bool loginAlerts = false;

  /// Change one or more settings and refresh every screen that listens.
  void update(void Function(AppSettings s) change) {
    change(this);
    notifyListeners();
  }
}
