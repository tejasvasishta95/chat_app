class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String body;
  final int createdAt;
  final String status; // pending, sent, delivered

  const Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    this.status = 'pending',
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'chat_id': chatId,
        'sender_id': senderId,
        'body': body,
        'created_at': createdAt,
        'status': status,
      };

  factory Message.fromMap(Map<String, Object?> m) => Message(
        id: m['id'] as String,
        chatId: m['chat_id'] as String,
        senderId: m['sender_id'] as String,
        body: m['body'] as String,
        createdAt: m['created_at'] as int,
        status: m['status'] as String,
      );
}