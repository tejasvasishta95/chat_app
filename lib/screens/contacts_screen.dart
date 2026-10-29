import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import '../widgets/prism_widgets.dart';

/// Contacts tab. Shows an empty state until the backend provides contacts.
class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return Scaffold(
      backgroundColor: c.card,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Contacts',
                      style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: c.ink)),
                  const SizedBox(height: 2),
                  Text('People you talk to on Prism',
                      style: TextStyle(fontSize: 13, color: c.muted)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search contacts...',
                  prefixIcon: Icon(Icons.search, size: 20, color: c.faint),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.people_outline, size: 48, color: c.faint),
                      const SizedBox(height: 12),
                      Text('No contacts yet',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: c.ink)),
                      const SizedBox(height: 4),
                      Text(
                        'Your contacts will appear here once your account is connected.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () =>
                            showComingSoon(context, 'Adding contacts'),
                        icon: const Icon(Icons.person_add_alt_1_outlined),
                        label: const Text('Add contact'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
