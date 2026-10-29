/// The signed-in user shown on the profile screen.
class PrismUser {
  final String name;
  final String username;
  final String email;

  const PrismUser({
    required this.name,
    required this.username,
    required this.email,
  });

  String get initial => name.isEmpty ? '?' : name[0].toUpperCase();

  PrismUser copyWith({String? name}) =>
      PrismUser(name: name ?? this.name, username: username, email: email);
}

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

/// PLACEHOLDER login service so the screens work today.
///
/// The backend team will replace the insides of these methods with
/// Firebase Auth (or their own API). The screens only call
/// signIn / register / signOut / currentUser, so nothing else changes.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  PrismUser? currentUser;

  Future<void> signIn({required String email, required String password}) async {
    await Future.delayed(const Duration(milliseconds: 700));
    if (!email.contains('@')) {
      throw const AuthException('Enter a valid email address.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }
    final handle = email.split('@').first;
    currentUser = PrismUser(
      name: _capitalise(handle),
      username: handle.toLowerCase(),
      email: email,
    );
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 900));
    currentUser = PrismUser(
      name: _capitalise(username),
      username: username.toLowerCase(),
      email: email,
    );
  }

  Future<void> signOut() async {
    currentUser = null;
  }

  void updateName(String name) {
    final user = currentUser;
    if (user != null) currentUser = user.copyWith(name: name);
  }

  static String _capitalise(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
