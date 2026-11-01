/// A conversation with one other person.
class Chat {
  final String id;
  final String peerId; // the other person's user ID
  final String name; // the other person's display name
  final String lastMessage;
  final int updatedAt;

  const Chat({
    required this.id,
    required this.peerId,
    required this.name,
    required this.lastMessage,
    required this.updatedAt,
  });

  /// Both phones must use the SAME chat ID for the same two people,
  /// so it is made from both user IDs, sorted and joined.
  /// e.g. idFor('uidB', 'uidA') == idFor('uidA', 'uidB') == 'uidA_uidB'
  static String idFor(String userA, String userB) {
    final ids = [userA, userB]..sort();
    return ids.join('_');
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'peer_id': peerId,
        'name': name,
        'last_message': lastMessage,
        'updated_at': updatedAt,
      };

  factory Chat.fromMap(Map<String, Object?> m) => Chat(
        id: m['id'] as String,
        peerId: (m['peer_id'] as String?) ?? '',
        name: m['name'] as String,
        lastMessage: m['last_message'] as String,
        updatedAt: m['updated_at'] as int,
      );
}
