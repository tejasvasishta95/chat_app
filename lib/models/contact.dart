/// A person you can chat with.
class Contact {
  /// Their user ID (Firebase uid later). Used as the chat's peerId.
  final String id;
  final String name;
  final String email;
  final int addedAt;

  const Contact({
    required this.id,
    required this.name,
    required this.email,
    required this.addedAt,
  });

  String get initial => name.isEmpty ? '?' : name[0].toUpperCase();

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'email': email,
        'added_at': addedAt,
      };

  factory Contact.fromMap(Map<String, Object?> m) => Contact(
        id: m['id'] as String,
        name: m['name'] as String,
        email: (m['email'] as String?) ?? '',
        addedAt: m['added_at'] as int,
      );
}
