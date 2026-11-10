import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// The signed-in user.
class PrismUser {
  /// Account ID. With Firebase this is the Firebase Auth `uid`.
  /// Used as senderId / receiverId on messages and in chat IDs.
  final String uid;

  /// Short ID used in the Bluetooth mesh. Will come from the user's public
  /// key (first 8 bytes of SHA-256) once KeyService is added.
  final String peerId;

  final String name;
  final String username;
  final String email;

  const PrismUser({
    required this.uid,
    required this.peerId,
    required this.name,
    required this.username,
    required this.email,
  });

  String get initial => name.isEmpty ? '?' : name[0].toUpperCase();

  PrismUser copyWith({String? name}) => PrismUser(
        uid: uid,
        peerId: peerId,
        name: name ?? this.name,
        username: username,
        email: email,
      );
}

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

/// Login service.
///
/// ┌──────────────────────── BACKEND TEAM ────────────────────────┐
/// │ This is a PLACEHOLDER so the app works today. Replace the     │
/// │ insides of signIn / register / signOut with Firebase Auth:    │
/// │   • signIn   → FirebaseAuth.signInWithEmailAndPassword        │
/// │   • register → createUserWithEmailAndPassword + save the      │
/// │                username to users/{uid} in Firestore           │
/// │   • uid      → FirebaseAuth.instance.currentUser!.uid         │
/// │ Throw AuthException('message') on errors; the screens show it.│
/// │ Keep the method names; the screens only call these.           │
/// └──────────────────────────────────────────────────────────────┘
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  PrismUser? currentUser;

  bool get isLoggedIn => currentUser != null;

  /// Read the saved user. Called once in main() before the app starts.
  Future<void> loadSavedUser() async {
    final p = await SharedPreferences.getInstance();
    final email = p.getString('user.email');
    if (email == null) return;

    final user = PrismUser(
      uid: p.getString('user.uid') ?? '',
      peerId: p.getString('user.peerId') ?? '',
      name: p.getString('user.name') ?? '',
      username: p.getString('user.username') ?? '',
      email: email,
    );

    // Users saved by an older app version have no IDs yet: create them.
    if (user.uid.isEmpty || user.peerId.isEmpty) {
      await _setUser(PrismUser(
        uid: user.uid.isEmpty ? _placeholderUid(email) : user.uid,
        peerId: user.peerId.isEmpty ? _placeholderPeerId(email) : user.peerId,
        name: user.name,
        username: user.username,
        email: user.email,
      ));
    } else {
      currentUser = user;
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    await Future.delayed(const Duration(milliseconds: 700));
    if (!email.contains('@')) {
      throw const AuthException('Enter a valid email address.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }
    final handle = email.split('@').first;
    await _setUser(PrismUser(
      uid: _placeholderUid(email),
      peerId: _placeholderPeerId(email),
      name: _capitalise(handle),
      username: handle.toLowerCase(),
      email: email,
    ));
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 900));
    await _setUser(PrismUser(
      uid: _placeholderUid(email),
      peerId: _placeholderPeerId(email),
      name: _capitalise(username),
      username: username.toLowerCase(),
      email: email,
    ));
  }

  /// Finds the user ID of the person with this email (for Add contact).
  ///
  /// BACKEND TEAM: replace with a Firestore lookup, e.g. query `users`
  /// where email == [email], return their uid, or throw
  /// AuthException('No Prism account with that email') if none.
  Future<String> lookupUserId(String email) async {
    if (!email.contains('@')) {
      throw const AuthException('Enter a valid email address.');
    }
    // Placeholder: the same ID that email gets when it signs in.
    return _placeholderUid(email);
  }

  Future<void> signOut() async {
    currentUser = null;
    final p = await SharedPreferences.getInstance();
    for (final key in [
      'user.uid',
      'user.peerId',
      'user.name',
      'user.username',
      'user.email',
    ]) {
      await p.remove(key);
    }
  }

  Future<void> updateName(String name) async {
    final user = currentUser;
    if (user != null) await _setUser(user.copyWith(name: name));
  }

  Future<void> _setUser(PrismUser user) async {
    currentUser = user;
    final p = await SharedPreferences.getInstance();
    await p.setString('user.uid', user.uid);
    await p.setString('user.peerId', user.peerId);
    await p.setString('user.name', user.name);
    await p.setString('user.username', user.username);
    await p.setString('user.email', user.email);
  }

  // Placeholder IDs until Firebase Auth (uid) and KeyService (peerId) exist.
  // Made from the email, so the same email always gets the same IDs
  // (logging out and in again keeps your messages as yours).
  static String _placeholderUid(String email) =>
      'local-${const Uuid().v5(Namespace.url.value, 'prism:${email.trim().toLowerCase()}')}';
  static String _placeholderPeerId(String email) => const Uuid()
      .v5(Namespace.url.value, 'prism-peer:${email.trim().toLowerCase()}')
      .replaceAll('-', '')
      .substring(0, 16);

  static String _capitalise(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
