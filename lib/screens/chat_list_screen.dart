import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/local_db.dart';
import '../models/chat.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  List<Chat> _chats = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final chats = await LocalDb.instance.getChats();
    if (mounted) setState(() => _chats = chats);
  }

  Future<void> _newChat() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New chat'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Name'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Create')),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await LocalDb.instance.addChat(Chat(
      id: const Uuid().v4(),
      name: name,
      lastMessage: '',
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    ));
    _load();
  }

  Future<void> _open(Chat chat) async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => ChatScreen(chat: chat)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chats')),
      body: _chats.isEmpty
          ? const Center(child: Text('No chats yet. Tap the pencil to start one.'))
          : ListView.separated(
              itemCount: _chats.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final c = _chats[i];
                return ListTile(
                  leading: CircleAvatar(child: Text(c.name[0].toUpperCase())),
                  title: Text(c.name),
                  subtitle: Text(c.lastMessage,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => _open(c),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _newChat,
        child: const Icon(Icons.edit),
      ),
    );
  }
}
