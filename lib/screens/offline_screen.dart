import 'package:flutter/material.dart';
import '../services/permission_service.dart';
import '../utils/app_theme.dart';
import '../widgets/prism_widgets.dart';
import 'permissions_screen.dart';

/// Offline mode tab: turn on nearby discovery and see nearby Prism users.
///
/// UI only. The offline/Bluetooth team's module will provide:
///   - startDiscovery() / stopDiscovery()
///   - a stream of nearby devices
/// Plug those into _toggle() and _devices below.
class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key});

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _NearbyDevice {
  final String name;
  final int hops; // 1 = directly connected, 2+ = relayed through others
  const _NearbyDevice(this.name, this.hops);
}

class _OfflineScreenState extends State<OfflineScreen> {
  bool _discovering = false;
  final List<_NearbyDevice> _devices = [];

  Future<void> _toggle(bool on) async {
    if (on && !await PermissionService.offlineReady()) {
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const PermissionsScreen()),
      );
      if (!await PermissionService.offlineReady()) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Offline mode needs Nearby devices and Location permissions.'),
        ));
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _discovering = on;
      _devices.clear();
    });
    // TODO(offline team): call startDiscovery()/stopDiscovery() here
    // and add found devices to _devices.
  }

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Offline mode',
                      style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: c.ink)),
                  const SizedBox(height: 2),
                  Text('Chat with people nearby, no internet needed',
                      style: TextStyle(fontSize: 13, color: c.muted)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // Status card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: _discovering
                    ? PrismColors.primaryGradient
                    : LinearGradient(
                        colors: [c.blobBlue, c.blobMint],
                      ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _discovering
                          ? Colors.white.withValues(alpha: 0.2)
                          : c.card,
                    ),
                    child: Icon(
                      _discovering
                          ? Icons.wifi_tethering
                          : Icons.wifi_tethering_off,
                      color: _discovering ? Colors.white : c.accent,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _discovering ? 'Mesh is on' : 'Mesh is off',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: _discovering ? Colors.white : c.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _discovering
                              ? 'Looking for nearby Prism users…'
                              : 'Turn on to be visible to people nearby',
                          style: TextStyle(
                            fontSize: 12,
                            color: _discovering
                                ? Colors.white.withValues(alpha: 0.85)
                                : c.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(value: _discovering, onChanged: _toggle),
                ],
              ),
            ),
            const SectionLabel('Nearby devices'),
            PrismCard(
              radius: 18,
              padding: const EdgeInsets.all(20),
              child: _devices.isEmpty
                  ? Column(
                      children: [
                        if (_discovering) ...[
                          const LinearProgressIndicator(minHeight: 3),
                          const SizedBox(height: 16),
                        ],
                        Icon(Icons.bluetooth_searching,
                            size: 40, color: c.faint),
                        const SizedBox(height: 10),
                        Text(
                          _discovering
                              ? 'Searching…'
                              : 'No nearby devices',
                          style: TextStyle(
                              fontWeight: FontWeight.w600, color: c.ink),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Keep Bluetooth on. Messages can hop through other phones to reach people further away.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: c.muted),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        for (final d in _devices)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: PrismAvatar(
                                letter: d.name[0].toUpperCase(), online: true),
                            title: Text(d.name),
                            subtitle: Text(d.hops == 1
                                ? 'Direct connection'
                                : 'Via ${d.hops - 1} other phone(s)'),
                          ),
                      ],
                    ),
            ),
            const SectionLabel('How it works'),
            const SettingsGroup(children: [
              _InfoRow(
                icon: Icons.bluetooth,
                title: 'Bluetooth mesh',
                text: 'Phones connect directly to each other nearby.',
              ),
              _InfoRow(
                icon: Icons.lock_outline,
                title: 'End-to-end private',
                text: 'Phones that relay a message cannot read it.',
              ),
              _InfoRow(
                icon: Icons.cloud_sync_outlined,
                title: 'Syncs when online',
                text: 'Offline messages upload once you have internet.',
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  const _InfoRow({required this.icon, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: c.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: c.ink)),
                const SizedBox(height: 2),
                Text(text, style: TextStyle(fontSize: 12, color: c.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
