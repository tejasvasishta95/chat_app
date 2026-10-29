import 'package:shared_preferences/shared_preferences.dart';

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
/// The backend team will replace the insides of signIn / register / signOut
/// with Firebase Auth (or their own API). The screens only call these
/// methods and read currentUser, so nothing else changes.
///
/// The signed-in user is saved on the phone, so the app stays logged in
/// after it is closed.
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
    currentUser = PrismUser(
      name: p.getString('user.name') ?? '',
      username: p.getString('user.username') ?? '',
      email: email,
    );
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
      name: _capitalise(username),
      username: username.toLowerCase(),
      email: email,
    ));
  }

  Future<void> signOut() async {
    currentUser = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('user.name');
    await p.remove('user.username');
    await p.remove('user.email');
  }

  Future<void> updateName(String name) async {
    final user = currentUser;
    if (user != null) await _setUser(user.copyWith(name: name));
  }

  Future<void> _setUser(PrismUser user) async {
    currentUser = user;
    final p = await SharedPreferences.getInstance();
    await p.setString('user.name', user.name);
    await p.setString('user.username', user.username);
    await p.setString('user.email', user.email);
  }

  static String _capitalise(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
