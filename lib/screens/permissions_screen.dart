import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../services/message_service.dart';
import '../services/permission_service.dart';
import '../utils/app_theme.dart';
import '../widgets/prism_widgets.dart';
import 'home_screen.dart';

/// After login or sign-up: show the permissions screen once, then the app.
Future<void> openAppAfterLogin(BuildContext context) async {
  await MessageService.instance.start();
  if (!context.mounted) return;
  final next = AppSettings.instance.permissionsIntroSeen
      ? const HomeScreen()
      : const PermissionsScreen(onboarding: true);
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => next),
    (_) => false,
  );
}

/// Explains and asks for Bluetooth, location and notification permissions.
///
/// onboarding = true  → shown once after login, ends by opening the app.
/// onboarding = false → opened from Profile or the Offline tab, ends by going back.
class PermissionsScreen extends StatefulWidget {
  final bool onboarding;
  const PermissionsScreen({super.key, this.onboarding = false});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen>
    with WidgetsBindingObserver {
  final Map<PermissionItem, PermissionState> _states = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Re-check when the user comes back from the phone's Settings app.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    for (final item in PermissionService.items) {
      _states[item] = await PermissionService.stateOf(item);
    }
    if (mounted) setState(() {});
  }

  bool get _requiredGranted => PermissionService.items
      .where((i) => i.required)
      .every((i) => _states[i] == PermissionState.granted);

  Future<void> _allow(PermissionItem item) async {
    if (_states[item] == PermissionState.blocked) {
      await PermissionService.openSettings();
      return;
    }
    await PermissionService.request(item);
    await _refresh();
  }

  Future<void> _allowAll() async {
    setState(() => _busy = true);
    var blocked = false;
    for (final item in PermissionService.items) {
      final state = _states[item];
      if (state == PermissionState.denied) {
        await PermissionService.request(item);
      } else if (state == PermissionState.blocked) {
        blocked = true;
      }
    }
    await _refresh();
    if (!mounted) return;
    setState(() => _busy = false);
    if (blocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
              'Some permissions are blocked. Allow them in Settings.'),
          action: SnackBarAction(
            label: 'Settings',
            onPressed: PermissionService.openSettings,
          ),
        ),
      );
    }
  }

  void _finish() {
    AppSettings.instance.update((s) => s.permissionsIntroSeen = true);
    if (widget.onboarding) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (_) => false,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    final ready = _requiredGranted;

    return Scaffold(
      appBar: widget.onboarding
          ? null
          : AppBar(
              backgroundColor: Colors.transparent,
              title: const Text('App permissions'),
            ),
      extendBodyBehindAppBar: !widget.onboarding,
      body: PrismBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                children: [
                  const Center(child: PrismLogo()),
                  const SizedBox(height: 20),
                  Text(
                    'Get Prism ready for offline chat',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Prism can work without internet by talking to phones near you. Allow these so it can.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: c.muted, height: 1.4),
                  ),
                  const SizedBox(height: 24),
                  for (final item in PermissionService.items) ...[
                    _PermissionCard(
                      item: item,
                      state: _states[item],
                      onAllow: () => _allow(item),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 12),
                  GradientButton(
                    label: ready ? 'Continue' : 'Allow all',
                    loading: _busy,
                    onPressed: ready ? _finish : _allowAll,
                  ),
                  if (!ready) ...[
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed: _finish,
                        child: Text(
                          widget.onboarding ? 'Skip for now' : 'Not now',
                          style: TextStyle(color: c.muted),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'You can change these anytime in Profile → App permissions.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: c.faint),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  final PermissionItem item;
  final PermissionState? state; // null while loading
  final VoidCallback onAllow;

  const _PermissionCard({
    required this.item,
    required this.state,
    required this.onAllow,
  });

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);

    Widget trailing;
    if (state == null) {
      trailing = const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else if (state == PermissionState.granted) {
      trailing = const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle, size: 18, color: PrismColors.online),
          SizedBox(width: 4),
          Text('Allowed',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: PrismColors.online,
              )),
        ],
      );
    } else {
      trailing = FilledButton.tonal(
        onPressed: onAllow,
        style: FilledButton.styleFrom(
          backgroundColor: c.accentSoft,
          foregroundColor: c.accent,
          visualDensity: VisualDensity.compact,
        ),
        child: Text(state == PermissionState.blocked ? 'Settings' : 'Allow'),
      );
    }

    return PrismCard(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(item.icon, color: c.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(item.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          )),
                    ),
                    if (!item.required) ...[
                      const SizedBox(width: 6),
                      Text('Optional',
                          style: TextStyle(fontSize: 11, color: c.faint)),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(item.description,
                    style:
                        TextStyle(fontSize: 12, color: c.muted, height: 1.35)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          trailing,
        ],
      ),
    );
  }
}
