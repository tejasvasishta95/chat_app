/// Message status values (the ticks in the chat).
class MessageStatus {
  static const pending = 'pending'; // 🕒 saved on this phone, not sent yet
  static const sent = 'sent'; // ✓  handed to the internet or the mesh
  static const delivered = 'delivered'; // ✓✓ reached the other phone
  static const read = 'read'; // ✓✓ (coloured) the other person opened it
  static const failed = 'failed'; // ⚠ could not be sent
}

/// How a message travelled.
class DeliveryRoute {
  static const none = ''; // not sent yet
  static const internet = 'internet'; // through the server (Firebase)
  static const mesh = 'mesh'; // phone-to-phone over Bluetooth
  static const gateway = 'gateway'; // mesh → a phone with internet → server
}

/// One chat message. Same fields on the phone, in Firestore and in mesh
/// packets, so the backend and Bluetooth teams can use it directly.
class Message {
  /// Unique ID (UUID). Used to ignore duplicates when a message arrives
  /// by both Bluetooth and internet.
  final String id;
  final String chatId;
  final String senderId; // user ID of the sender
  final String receiverId; // user ID of the receiver
  final String body; // the text (encrypted before it leaves the phone)
  final int createdAt; // milliseconds since 1970
  final String status; // MessageStatus
  final String via; // DeliveryRoute
  final bool synced; // true once the server has a copy

  const Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.receiverId,
    required this.body,
    required this.createdAt,
    this.status = MessageStatus.pending,
    this.via = DeliveryRoute.none,
    this.synced = false,
  });

  Message copyWith({String? status, String? via, bool? synced}) => Message(
        id: id,
        chatId: chatId,
        senderId: senderId,
        receiverId: receiverId,
        body: body,
        createdAt: createdAt,
        status: status ?? this.status,
        via: via ?? this.via,
        synced: synced ?? this.synced,
      );

  /// For the local SQLite database.
  Map<String, Object?> toMap() => {
        'id': id,
        'chat_id': chatId,
        'sender_id': senderId,
        'receiver_id': receiverId,
        'body': body,
        'created_at': createdAt,
        'status': status,
        'via': via,
        'synced': synced ? 1 : 0,
      };

  factory Message.fromMap(Map<String, Object?> m) => Message(
        id: m['id'] as String,
        chatId: m['chat_id'] as String,
        senderId: m['sender_id'] as String,
        receiverId: (m['receiver_id'] as String?) ?? '',
        body: m['body'] as String,
        createdAt: m['created_at'] as int,
        status: m['status'] as String,
        via: (m['via'] as String?) ?? DeliveryRoute.none,
        synced: (m['synced'] as int? ?? 0) == 1,
      );

  /// For Firestore / JSON (camelCase field names, as in the architecture PDF).
  Map<String, Object?> toJson() => {
        'id': id,
        'chatId': chatId,
        'senderId': senderId,
        'receiverId': receiverId,
        'body': body,
        'createdAt': createdAt,
        'status': status,
        'via': via,
      };

  factory Message.fromJson(Map<String, Object?> j) => Message(
        id: j['id'] as String,
        chatId: j['chatId'] as String,
        senderId: j['senderId'] as String,
        receiverId: (j['receiverId'] as String?) ?? '',
        body: j['body'] as String,
        createdAt: (j['createdAt'] as num).toInt(),
        status: (j['status'] as String?) ?? MessageStatus.sent,
        via: (j['via'] as String?) ?? DeliveryRoute.internet,
        synced: true,
      );
}
