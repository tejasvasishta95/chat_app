import 'package:flutter/material.dart';
import '../data/local_db.dart';
import '../models/contact.dart';
import '../services/message_service.dart';
import '../utils/app_theme.dart';
import '../widgets/prism_widgets.dart';
import 'add_contact_screen.dart';
import 'chat_screen.dart';

/// Opens (or creates) the chat with [contact].
Future<void> openChatWith(BuildContext context, Contact contact) async {
  final chat = await MessageService.instance
      .startChat(peerId: contact.id, name: contact.name);
  if (!context.mounted) return;
  await Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => ChatScreen(chat: chat)));
}

/// Contacts tab: search, list, add and remove people.
class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final _search = TextEditingController();
  List<Contact> _contacts = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
    // Refresh whenever a contact is added or removed anywhere in the app.
    LocalDb.instance.contactsVersion.addListener(_load);
  }

  @override
  void dispose() {
    LocalDb.instance.contactsVersion.removeListener(_load);
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final List<Contact> contacts;
    try {
      contacts = await LocalDb.instance.getContacts();
    } catch (_) {
      return; // database closed (e.g. during logout)
    }
    if (mounted) {
      setState(() {
        _contacts = contacts;
        _loaded = true;
      });
    }
  }

  Future<void> _add() async {
    final added = await Navigator.of(context).push<Contact>(
      MaterialPageRoute(builder: (_) => const AddContactScreen()),
    );
    if (added != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${added.name} added to contacts')),
      );
    }
  }

  Future<void> _remove(Contact contact) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${contact.name}?'),
        content: const Text(
            'They will be removed from your contacts. Your chat with them stays.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style:
                FilledButton.styleFrom(backgroundColor: PrismColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await LocalDb.instance.deleteContact(contact.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    final query = _search.text.trim().toLowerCase();
    final contacts = query.isEmpty
        ? _contacts
        : _contacts
            .where((x) =>
                x.name.toLowerCase().contains(query) ||
                x.email.toLowerCase().contains(query))
            .toList();

    return Scaffold(
      backgroundColor: c.card,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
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
                  IconButton.filledTonal(
                    onPressed: _add,
                    tooltip: 'Add contact',
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search contacts...',
                  prefixIcon: Icon(Icons.search, size: 20, color: c.faint),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            if (contacts.isNotEmpty)
              SectionLabel('${contacts.length} contacts',
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 6)),
            Expanded(
              child: !_loaded
                  ? const SizedBox()
                  : contacts.isEmpty
                      ? _EmptyContacts(
                          searching: query.isNotEmpty, onAdd: _add)
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
                          itemCount: contacts.length,
                          itemBuilder: (context, i) => ContactTile(
                            contact: contacts[i],
                            onTap: () => openChatWith(context, contacts[i]),
                            onLongPress: () => _remove(contacts[i]),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One row in a contacts list (also used by the contact picker).
class ContactTile extends StatelessWidget {
  final Contact contact;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const ContactTile({
    super.key,
    required this.contact,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            PrismAvatar(letter: contact.initial, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(contact.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: c.ink)),
                  const SizedBox(height: 2),
                  Text(contact.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: c.muted)),
                ],
              ),
            ),
            Icon(Icons.chat_bubble_outline, size: 20, color: c.faint),
          ],
        ),
      ),
    );
  }
}

class _EmptyContacts extends StatelessWidget {
  final bool searching;
  final VoidCallback onAdd;
  const _EmptyContacts({required this.searching, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline, size: 48, color: c.faint),
            const SizedBox(height: 12),
            Text(searching ? 'No contacts found' : 'No contacts yet',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: c.ink)),
            const SizedBox(height: 4),
            Text(
              searching
                  ? 'Try a different name or email.'
                  : 'Add people by their Prism email to start chatting.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
            if (!searching) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: const Text('Add contact'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
