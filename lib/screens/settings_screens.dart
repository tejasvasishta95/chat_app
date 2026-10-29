import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../utils/app_theme.dart';
import '../widgets/prism_widgets.dart';

AppSettings get _s => AppSettings.instance;

// ───────────────────────── Appearance ─────────────────────────

class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) {
        final c = PrismColors.of(context);
        Widget option(ThemeMode mode, IconData icon, String label, String sub) =>
            ChoiceTile(
              icon: icon,
              label: label,
              subtitle: sub,
              selected: _s.themeMode == mode,
              onTap: () => _s.update((s) => s.themeMode = mode),
            );

        return SettingsScaffold(
          title: 'Appearance',
          subtitle: 'Theme and visual preferences',
          children: [
            const SizedBox(height: 8),
            PrismCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Theme',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: c.ink)),
                  const SizedBox(height: 2),
                  Text('Choose how Prism looks',
                      style: TextStyle(fontSize: 12, color: c.muted)),
                  const SizedBox(height: 12),
                  option(ThemeMode.light, Icons.light_mode_outlined, 'Light',
                      "Use Prism's light appearance"),
                  option(ThemeMode.dark, Icons.dark_mode_outlined, 'Dark',
                      'Use a darker appearance'),
                  option(ThemeMode.system, Icons.settings_suggest_outlined,
                      'System', 'Follow your device settings'),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

// ──────────────────────── Notifications ───────────────────────

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) => SettingsScaffold(
        title: 'Notifications',
        subtitle: 'Manage how Prism notifies you',
        children: [
          const SizedBox(height: 8),
          SettingsGroup(children: [
            SwitchTile(
              title: 'Message notifications',
              subtitle: 'Get notified when you receive a new message',
              value: _s.messageNotifications,
              onChanged: (v) => _s.update((s) => s.messageNotifications = v),
            ),
            SwitchTile(
              title: 'Notification sound',
              subtitle: 'Play a sound when you receive a message',
              value: _s.notificationSound,
              onChanged: (v) => _s.update((s) => s.notificationSound = v),
            ),
            SwitchTile(
              title: 'Pop-up notifications',
              subtitle: 'Show alerts on top of other apps',
              value: _s.popupNotifications,
              onChanged: (v) => _s.update((s) => s.popupNotifications = v),
            ),
            SwitchTile(
              title: 'Notification preview',
              subtitle: 'Show message content in notifications',
              value: _s.notificationPreview,
              onChanged: (v) => _s.update((s) => s.notificationPreview = v),
            ),
          ]),
        ],
      ),
    );
  }
}

// ─────────────────────────── Privacy ──────────────────────────

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const _options = ['Everyone', 'Contacts only', 'Nobody'];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) {
        final c = PrismColors.of(context);

        Widget group(String title, String sub, String current,
            void Function(AppSettings s, String v) setter) {
          return PrismCard(
            radius: 18,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: c.ink)),
                const SizedBox(height: 2),
                Text(sub, style: TextStyle(fontSize: 12, color: c.muted)),
                const SizedBox(height: 10),
                for (final o in _options)
                  ChoiceTile(
                    label: o,
                    selected: current == o,
                    onTap: () => _s.update((s) => setter(s, o)),
                  ),
              ],
            ),
          );
        }

        return SettingsScaffold(
          title: 'Privacy',
          subtitle: 'Control who can see your information',
          children: [
            const SizedBox(height: 8),
            group('Online status', "Choose who can see when you're online",
                _s.onlineStatus, (s, v) => s.onlineStatus = v),
            const SizedBox(height: 14),
            group('Last seen', 'Choose who can see when you were last active',
                _s.lastSeen, (s, v) => s.lastSeen = v),
            const SizedBox(height: 14),
            group('Profile photo', 'Choose who can see your profile photo',
                _s.profilePhoto, (s, v) => s.profilePhoto = v),
            const SizedBox(height: 14),
            SettingsGroup(children: [
              SwitchTile(
                title: 'Read receipts',
                subtitle: "Let others know when you've read their messages",
                value: _s.readReceipts,
                onChanged: (v) => _s.update((s) => s.readReceipts = v),
              ),
              SwitchTile(
                title: 'Typing indicator',
                subtitle: "Let others know when you're typing",
                value: _s.typingIndicator,
                onChanged: (v) => _s.update((s) => s.typingIndicator = v),
              ),
            ]),
          ],
        );
      },
    );
  }
}

// ─────────────────────────── Security ─────────────────────────

class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) {
        final c = PrismColors.of(context);

        Widget status(String title, String sub, String value, bool good) =>
            SettingsTile(
              title: title,
              subtitle: sub,
              trailing: Text(value,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: good ? PrismColors.online : c.faint,
                  )),
            );

        return SettingsScaffold(
          title: 'Security',
          subtitle: 'Protect your Prism account',
          children: [
            const SizedBox(height: 8),
            SettingsGroup(children: [
              SettingsTile(
                title: 'Change password',
                subtitle: 'Update your Prism account password',
                onTap: () => showComingSoon(context, 'Changing password'),
                trailing: Text('Change',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: c.accent)),
              ),
              SwitchTile(
                title: 'Two-factor authentication',
                subtitle: 'Add an extra layer of protection to your account',
                value: _s.twoFactor,
                onChanged: (v) => _s.update((s) => s.twoFactor = v),
              ),
              if (_s.twoFactor)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: c.accentSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Two-factor authentication enabled',
                          style: TextStyle(
                              fontWeight: FontWeight.w600, color: c.accent)),
                      const SizedBox(height: 4),
                      Text(
                        'Setup and verification will be connected when backend authentication is added.',
                        style: TextStyle(fontSize: 12, color: c.inkSoft),
                      ),
                    ],
                  ),
                ),
              SwitchTile(
                title: 'Login alerts',
                subtitle: 'Get notified when your account is used on a new device',
                value: _s.loginAlerts,
                onChanged: (v) => _s.update((s) => s.loginAlerts = v),
              ),
            ]),
            const SectionLabel('Active sessions'),
            SettingsGroup(children: [
              ListTile(
                leading: Icon(Icons.smartphone, color: c.inkSoft),
                title: Text('This device',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: c.ink)),
                subtitle: Text('Android • Prism app',
                    style: TextStyle(fontSize: 12, color: c.muted)),
                trailing: const Text('Active',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: PrismColors.online)),
              ),
            ]),
            const SectionLabel('Security information'),
            SettingsGroup(children: [
              status('Account protection',
                  'Your account is protected with Prism security controls',
                  'Protected', true),
              status('Two-factor authentication',
                  'Additional account protection',
                  _s.twoFactor ? 'Enabled' : 'Disabled', _s.twoFactor),
              status('Login alerts', 'Alerts for new device sign-ins',
                  _s.loginAlerts ? 'Enabled' : 'Disabled', _s.loginAlerts),
            ]),
          ],
        );
      },
    );
  }
}

// ──────────────────────── Blocked users ───────────────────────

class BlockedUsersScreen extends StatelessWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return SettingsScaffold(
      title: 'Blocked users',
      subtitle: 'Manage blocked accounts',
      children: [
        const SizedBox(height: 60),
        Icon(Icons.block, size: 48, color: c.faint),
        const SizedBox(height: 12),
        Center(
          child: Text("You haven't blocked anyone",
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600, color: c.ink)),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text('People you block will appear here.',
              style: TextStyle(fontSize: 13, color: c.muted)),
        ),
      ],
    );
  }
}
