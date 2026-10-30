import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide settings (theme, notifications, privacy, security toggles).
/// Saved on the phone, so they survive closing the app.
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

  // Onboarding
  bool permissionsIntroSeen = false;

  /// Read saved settings. Called once in main() before the app starts.
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();

    final theme = p.getInt('themeMode');
    if (theme != null && theme >= 0 && theme < ThemeMode.values.length) {
      themeMode = ThemeMode.values[theme];
    }

    messageNotifications =
        p.getBool('messageNotifications') ?? messageNotifications;
    notificationSound = p.getBool('notificationSound') ?? notificationSound;
    popupNotifications = p.getBool('popupNotifications') ?? popupNotifications;
    notificationPreview =
        p.getBool('notificationPreview') ?? notificationPreview;

    onlineStatus = p.getString('onlineStatus') ?? onlineStatus;
    lastSeen = p.getString('lastSeen') ?? lastSeen;
    profilePhoto = p.getString('profilePhoto') ?? profilePhoto;
    readReceipts = p.getBool('readReceipts') ?? readReceipts;
    typingIndicator = p.getBool('typingIndicator') ?? typingIndicator;

    twoFactor = p.getBool('twoFactor') ?? twoFactor;
    loginAlerts = p.getBool('loginAlerts') ?? loginAlerts;

    permissionsIntroSeen =
        p.getBool('permissionsIntroSeen') ?? permissionsIntroSeen;
  }

  /// Change one or more settings, refresh the screens and save.
  void update(void Function(AppSettings s) change) {
    change(this);
    notifyListeners();
    _save();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('themeMode', themeMode.index);

    await p.setBool('messageNotifications', messageNotifications);
    await p.setBool('notificationSound', notificationSound);
    await p.setBool('popupNotifications', popupNotifications);
    await p.setBool('notificationPreview', notificationPreview);

    await p.setString('onlineStatus', onlineStatus);
    await p.setString('lastSeen', lastSeen);
    await p.setString('profilePhoto', profilePhoto);
    await p.setBool('readReceipts', readReceipts);
    await p.setBool('typingIndicator', typingIndicator);

    await p.setBool('twoFactor', twoFactor);
    await p.setBool('loginAlerts', loginAlerts);

    await p.setBool('permissionsIntroSeen', permissionsIntroSeen);
  }
}
