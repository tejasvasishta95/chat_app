import 'package:flutter/material.dart';
import '../services/connectivity_service.dart';
import '../services/transports/mesh_transport.dart';
import '../utils/app_theme.dart';

const _offlineColor = Color(0xFFF97316); // orange

/// Rebuilds [builder] whenever the connection changes.
class _ConnectionBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, bool online) builder;
  const _ConnectionBuilder({required this.builder});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ConnectivityService.instance.isOnline,
      builder: (context, online, _) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: KeyedSubtree(
          key: ValueKey(online),
          child: builder(context, online),
        ),
      ),
    );
  }
}

/// Pill badge: "● Online" (green) or "● Offline · Mesh" (orange).
/// Used in the Chats header.
class ConnectionBadge extends StatelessWidget {
  const ConnectionBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return _ConnectionBuilder(builder: (context, online) {
      final color = online ? PrismColors.online : _offlineColor;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            ValueListenableBuilder<int>(
              valueListenable: MeshTransport.nearbyCount,
              builder: (context, nearby, _) => Text(
                (online ? 'Online' : 'Offline · Mesh') +
                    (nearby > 0 ? ' · $nearby nearby' : ''),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

/// Small text for the chat screen header:
/// "Private chat · Online" or "Private chat · Offline (mesh)".
class ConnectionStatusText extends StatelessWidget {
  const ConnectionStatusText({super.key});

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return _ConnectionBuilder(builder: (context, online) {
      final color = online ? PrismColors.online : _offlineColor;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Private chat · ',
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w500, color: c.muted)),
          ValueListenableBuilder<int>(
            valueListenable: MeshTransport.nearbyCount,
            builder: (context, nearby, _) => Text(
              (online ? 'Online' : 'Offline (mesh)') +
                  (nearby > 0 ? ' · $nearby nearby' : ''),
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: color),
            ),
          ),
        ],
      );
    });
  }
}

/// Orange banner shown at the top of a chat when there is no internet.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return _ConnectionBuilder(builder: (context, online) {
      if (online) return const SizedBox(width: double.infinity);
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: _offlineColor.withValues(alpha: 0.12),
        child: Row(
          children: [
            const Icon(Icons.wifi_off_rounded, size: 18, color: _offlineColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "You're offline. Messages will go through nearby phones, or send when you're back online.",
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: PrismColors.of(context).inkSoft,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
