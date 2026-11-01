import 'dart:async';
import 'package:flutter/material.dart';
import '../data/local_db.dart';
import '../models/chat.dart';
import '../models/message.dart';
import '../services/message_service.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/connection_status.dart';
import '../widgets/prism_widgets.dart';

class ChatScreen extends StatefulWidget {
  final Chat chat;
  const ChatScreen({super.key, required this.chat});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  String get myId => MessageService.instance.myId;
  StreamSubscription<String>? _changes;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<Message> _messages = [];

  @override
  void initState() {
    super.initState();
    _load();
    // Refresh when a message arrives or its ticks change.
    _changes = MessageService.instance.changes
        .where((chatId) => chatId == widget.chat.id)
        .listen((_) => _load());
  }

  @override
  void dispose() {
    _changes?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final msgs = await LocalDb.instance.getMessages(widget.chat.id);
    if (!mounted) return;
    setState(() => _messages = msgs);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    // Saved on the phone first, then delivered by internet or mesh.
    await MessageService.instance.send(widget.chat, text);
  }

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    final letter = widget.chat.name[0].toUpperCase();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            PrismAvatar(letter: letter, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.chat.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  const ConnectionStatusText(),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.search, color: c.muted),
            onPressed: () => showComingSoon(context, 'Search in chat'),
          ),
          IconButton(
            icon: Icon(Icons.more_vert, color: c.muted),
            onPressed: () => showComingSoon(context, 'Chat options'),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: c.border),
        ),
      ),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c.background, c.blobPurple.withValues(alpha: 0.5)],
          ),
        ),
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: _messages.isEmpty
                  ? Center(
                      child: Text('Say hi to ${widget.chat.name} 👋',
                          style: TextStyle(color: c.muted)),
                    )
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      itemCount: _messages.length,
                      itemBuilder: (context, i) {
                        final msg = _messages[i];
                        final time =
                            DateTime.fromMillisecondsSinceEpoch(msg.createdAt);
                        final showDay = i == 0 ||
                            !isSameDay(
                                DateTime.fromMillisecondsSinceEpoch(
                                    _messages[i - 1].createdAt),
                                time);
                        return Column(
                          children: [
                            if (showDay) _DayChip(label: formatDayLabel(time)),
                            _Bubble(
                              message: msg,
                              isMe: msg.senderId == myId,
                              letter: letter,
                            ),
                          ],
                        );
                      },
                    ),
            ),
            _Composer(controller: _input, onSend: _send),
          ],
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  final String label;
  const _DayChip({required this.label});

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.border),
        ),
        child: Text(label, style: TextStyle(fontSize: 11, color: c.muted)),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final Message message;
  final bool isMe;
  final String letter;
  const _Bubble(
      {required this.message, required this.isMe, required this.letter});

  IconData _statusIcon(String s) => switch (s) {
        MessageStatus.sent => Icons.done,
        MessageStatus.delivered || MessageStatus.read => Icons.done_all,
        MessageStatus.failed => Icons.error_outline,
        _ => Icons.schedule, // pending
      };

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    final time = formatClock(
        DateTime.fromMillisecondsSinceEpoch(message.createdAt));
    final metaColor = isMe ? c.sentMeta : c.faint;

    final bubble = Container(
      constraints:
          BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      decoration: BoxDecoration(
        color: isMe ? c.sentBubble : c.receivedBubble,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(20),
          topRight: const Radius.circular(20),
          bottomLeft: Radius.circular(isMe ? 20 : 6),
          bottomRight: Radius.circular(isMe ? 6 : 20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message.body,
            style: TextStyle(
              fontSize: 14.5,
              height: 1.4,
              color: isMe ? c.sentText : c.inkSoft,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(time, style: TextStyle(fontSize: 10, color: metaColor)),
              if (isMe) ...[
                const SizedBox(width: 4),
                Icon(
                  _statusIcon(message.status),
                  size: 13,
                  color: message.status == MessageStatus.read
                      ? c.accent
                      : message.status == MessageStatus.failed
                          ? PrismColors.danger
                          : metaColor,
                ),
                if (message.via == DeliveryRoute.mesh ||
                    message.via == DeliveryRoute.gateway) ...[
                  const SizedBox(width: 3),
                  Icon(Icons.bluetooth, size: 11, color: metaColor),
                ],
              ],
            ],
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            PrismAvatar(letter: letter, size: 30),
            const SizedBox(width: 8),
          ],
          bubble,
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  const _Composer({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: c.border),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF233448).withValues(alpha: 0.08),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.add, color: c.muted),
                    onPressed: () => showComingSoon(context, 'Attachments'),
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(fontSize: 15, color: c.ink),
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.sentiment_satisfied_alt_outlined,
                        color: c.muted),
                    onPressed: () => showComingSoon(context, 'Emoji'),
                  ),
                  _SendButton(onTap: onSend),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text('Private by design • Your conversations stay yours',
                style: TextStyle(fontSize: 10, color: c.faint)),
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  final VoidCallback onTap;
  const _SendButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        width: 46,
        height: 46,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF31536C), Color(0xFF707FF1)],
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}
