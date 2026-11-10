import 'dart:async';
import 'package:flutter/material.dart';
import '../data/local_db.dart';
import '../models/chat.dart';
import '../models/contact.dart';
import '../services/message_service.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/connection_status.dart';
import '../widgets/prism_widgets.dart';
import 'add_contact_screen.dart';
import 'chat_screen.dart';
import 'contacts_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _search = TextEditingController();
  List<Chat> _chats = [];
  StreamSubscription<String>? _changes;

  @override
  void initState() {
    super.initState();
    _load();
    // Refresh when any chat changes (new message, new chat...).
    _changes = MessageService.instance.changes.listen((_) => _load());
  }

  @override
  void dispose() {
    _changes?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final chats = await LocalDb.instance.getChats();
    if (mounted) setState(() => _chats = chats);
  }

  /// "+" button: pick a contact (or add a new one) and open the chat.
  Future<void> _newChat() async {
    final contacts = await LocalDb.instance.getContacts();
    if (!mounted) return;
    final picked = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => _ContactPicker(contacts: contacts),
    );
    if (!mounted || picked == null) return;

    Contact? contact = picked is Contact ? picked : null;
    if (picked == _ContactPicker.addNew) {
      contact = await Navigator.of(context).push<Contact>(
        MaterialPageRoute(builder: (_) => const AddContactScreen()),
      );
    }
    if (contact == null || !mounted) return;
    await openChatWith(context, contact);
    _load();
  }

  /// Long-press a chat → "Delete chat?" (this phone only).
  Future<void> _confirmDelete(Chat chat) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete chat with ${chat.name}?'),
        content: const Text(
            'All messages in this chat will be deleted from this phone. '
            'Your contact stays.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style:
                FilledButton.styleFrom(backgroundColor: PrismColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await MessageService.instance.deleteChat(chat.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Chat with ${chat.name} deleted')),
    );
  }

  Future<void> _open(Chat chat) async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => ChatScreen(chat: chat)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    final query = _search.text.trim().toLowerCase();
    final chats = query.isEmpty
        ? _chats
        : _chats.where((ch) => ch.name.toLowerCase().contains(query)).toList();

    return Scaffold(
      backgroundColor: c.card,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Chats',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: c.ink,
                            )),
                        const SizedBox(height: 2),
                        Text('Your private conversations',
                            style: TextStyle(fontSize: 13, color: c.muted)),
                        const SizedBox(height: 8),
                        const ConnectionBadge(),
                      ],
                    ),
                  ),
                  _CircleButton(icon: Icons.add, onTap: _newChat),
                ],
              ),
            ),
            // Search
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search conversations...',
                  prefixIcon: Icon(Icons.search, size: 20, color: c.faint),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SectionLabel('Recent',
                padding: EdgeInsets.fromLTRB(24, 18, 24, 6)),
            Expanded(
              child: chats.isEmpty
                  ? _EmptyChats(searching: query.isNotEmpty, onNew: _newChat)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
                      itemCount: chats.length,
                      itemBuilder: (context, i) => _ChatTile(
                        chat: chats[i],
                        onTap: () => _open(chats[i]),
                        onLongPress: () => _confirmDelete(chats[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  final Chat chat;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  const _ChatTile(
      {required this.chat, required this.onTap, required this.onLongPress});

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
            PrismAvatar(letter: chat.name[0].toUpperCase(), size: 50),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(chat.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      )),
                  const SizedBox(height: 3),
                  Text(
                    chat.lastMessage.isEmpty
                        ? 'No messages yet'
                        : chat.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: c.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(formatChatTime(chat.updatedAt),
                style: TextStyle(fontSize: 11, color: c.faint)),
          ],
        ),
      ),
    );
  }
}

class _EmptyChats extends StatelessWidget {
  final bool searching;
  final VoidCallback onNew;
  const _EmptyChats({required this.searching, required this.onNew});

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.forum_outlined, size: 48, color: c.faint),
            const SizedBox(height: 12),
            Text(
              searching ? 'No conversations found' : 'No conversations yet',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600, color: c.ink),
            ),
            const SizedBox(height: 4),
            Text(
              searching
                  ? 'Try a different name.'
                  : 'Tap + to start your first private chat.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return Material(
      color: c.card,
      shape: CircleBorder(side: BorderSide(color: c.border)),
      elevation: 2,
      shadowColor: Colors.black26,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 46,
          height: 46,
          child: Icon(icon, color: c.inkSoft),
        ),
      ),
    );
  }
}


/// Bottom sheet listing contacts, with "Add new contact" at the top.
class _ContactPicker extends StatelessWidget {
  static const addNew = 'add-new-contact';
  final List<Contact> contacts;
  const _ContactPicker({required this.contacts});

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text('New conversation',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700, color: c.ink)),
            ),
            ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              leading: CircleAvatar(
                backgroundColor: c.accentSoft,
                child: Icon(Icons.person_add_alt_1_outlined, color: c.accent),
              ),
              title: Text('Add new contact',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: c.accent)),
              onTap: () => Navigator.pop(context, addNew),
            ),
            if (contacts.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text('No contacts yet. Add someone to start chatting.',
                    style: TextStyle(fontSize: 13, color: c.muted)),
              )
            else ...[
              const SectionLabel('Contacts',
                  padding: EdgeInsets.fromLTRB(14, 12, 14, 4)),
              for (final contact in contacts)
                ContactTile(
                  contact: contact,
                  onTap: () => Navigator.pop(context, contact),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
