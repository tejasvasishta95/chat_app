import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/message_service.dart';
import '../utils/app_theme.dart';
import '../widgets/prism_widgets.dart';
import 'login_screen.dart';
import 'permissions_screen.dart';
import 'settings_screens.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  PrismUser get _user =>
      AuthService.instance.currentUser ??
      const PrismUser(
        uid: '',
        peerId: '',
        name: 'Your Profile',
        username: 'username',
        email: 'your@email.com',
      );

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  Future<void> _editName() async {
    final controller = TextEditingController(text: _user.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Your name'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Save')),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await AuthService.instance.updateName(name);
    if (mounted) setState(() {});
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to use Prism.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: PrismColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await MessageService.instance.stop();
    await AuthService.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    final user = _user;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            // Header card
            PrismCard(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      PrismAvatar(
                        letter: user.initial,
                        size: 76,
                        gradient: PrismColors.profileGradient,
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Material(
                          color: c.card,
                          shape: const CircleBorder(),
                          elevation: 2,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () =>
                                showComingSoon(context, 'Profile photos'),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child:
                                  Icon(Icons.edit, size: 14, color: c.inkSoft),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            )),
                        const SizedBox(height: 2),
                        Text('@${user.username}',
                            style: TextStyle(fontSize: 13, color: c.muted)),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: PrismColors.online,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text('Online',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: PrismColors.online,
                                    )),
                              ],
                            ),
                            Material(
                              color: c.accentSoft,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: _editName,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  child: Text('Edit Profile',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: c.accent,
                                      )),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SectionLabel('Profile'),
            SettingsGroup(children: [
              SettingsTile(title: 'Name', subtitle: user.name, onTap: _editName),
              SettingsTile(title: 'Username', subtitle: '@${user.username}'),
              SettingsTile(title: 'Email', subtitle: user.email),
            ]),

            const SectionLabel('Preferences'),
            SettingsGroup(children: [
              SettingsTile(
                title: 'Appearance',
                subtitle: 'Theme and visual preferences',
                onTap: () => _open(const AppearanceScreen()),
              ),
              SettingsTile(
                title: 'Notifications',
                subtitle: 'Messages, mentions and alerts',
                onTap: () => _open(const NotificationsScreen()),
              ),
            ]),

            const SectionLabel('Privacy & security'),
            SettingsGroup(children: [
              SettingsTile(
                title: 'Privacy',
                subtitle: 'Control who can contact you',
                onTap: () => _open(const PrivacyScreen()),
              ),
              SettingsTile(
                title: 'Security',
                subtitle: 'Password and account security',
                onTap: () => _open(const SecurityScreen()),
              ),
              SettingsTile(
                title: 'App permissions',
                subtitle: 'Bluetooth, location and notifications',
                onTap: () => _open(const PermissionsScreen()),
              ),
              SettingsTile(
                title: 'Blocked users',
                subtitle: 'Manage blocked accounts',
                onTap: () => _open(const BlockedUsersScreen()),
              ),
            ]),

            const SectionLabel('Account'),
            SettingsGroup(children: [
              SettingsTile(
                title: 'Log out',
                subtitle: 'Sign out of this Prism account',
                color: PrismColors.danger,
                onTap: _logout,
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
