class Chat {
  final String id;
  final String name;
  final String lastMessage;
  final int updatedAt;

  const Chat({
    required this.id,
    required this.name,
    required this.lastMessage,
    required this.updatedAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'last_message': lastMessage,
        'updated_at': updatedAt,
      };

  factory Chat.fromMap(Map<String, Object?> m) => Chat(
        id: m['id'] as String,
        name: m['name'] as String,
        lastMessage: m['last_message'] as String,
        updatedAt: m['updated_at'] as int,
      );
}
