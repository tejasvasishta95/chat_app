import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// The signed-in user.
class PrismUser {
  /// Firebase Auth `uid`. Used as senderId / receiverId and in chat IDs.
  final String uid;

  /// Short ID used in the Bluetooth mesh. Made from the uid for now;
  /// will come from the user's public key once KeyService is added.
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

/// Real login with Firebase Authentication.
///
/// - Accounts: Firebase Auth (email + password)
/// - Profiles: Firestore `users/{uid}` = uid, name, username, email, peerId
///   (lets other people find you by email in Add contact)
/// - The profile is also cached on the phone, so the app opens offline.
///
/// The screens only call signIn / register / signOut / updateName /
/// lookupUserId / sendPasswordReset and read [currentUser].
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  PrismUser? currentUser;

  bool get isLoggedIn => currentUser != null;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  CollectionReference<Map<String, dynamic>> get _users =>
      FirebaseFirestore.instance.collection('users');

  static const _timeout = Duration(seconds: 8);
  static const _saveTimeout = Duration(seconds: 20);

  // ─────────────────────────── Start-up ───────────────────────────

  /// Called once in main(). Firebase remembers the login on the phone,
  /// so this works offline too.
  Future<void> loadSavedUser() async {
    final p = await SharedPreferences.getInstance();
    final fu = _auth.currentUser;
    if (fu == null) {
      await _clearCache(p);
      currentUser = null;
      return;
    }

    final email = (fu.email ?? '').toLowerCase();
    final cached = p.getString('user.uid') == fu.uid;
    currentUser = PrismUser(
      uid: fu.uid,
      peerId: (cached ? p.getString('user.peerId') : null) ?? _peerIdFor(fu.uid),
      name: (cached ? p.getString('user.name') : null) ??
          fu.displayName ??
          _capitalise(_handle(email)),
      username: (cached ? p.getString('user.username') : null) ?? _handle(email),
      email: email,
    );
    // Get the latest name/username from Firestore in the background.
    unawaited(_refreshProfile());
  }

  // ─────────────────────────── Sign in / up ───────────────────────────

  Future<void> signIn({required String email, required String password}) async {
    try {
      final sw = Stopwatch()..start();
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      debugPrint('Prism auth: password checked in ${sw.elapsedMilliseconds} ms');
      await _afterLogin(cred.user!);
      debugPrint('Prism auth: login ready in ${sw.elapsedMilliseconds} ms');
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final uname = username.trim().toLowerCase();

    // Usernames must be unique (skipped if there is no connection).
    try {
      final taken = await _users
          .where('username', isEqualTo: uname)
          .limit(1)
          .get()
          .timeout(_timeout);
      if (taken.docs.isNotEmpty) {
        throw const AuthException('That username is taken. Try another one.');
      }
    } on AuthException {
      rethrow;
    } catch (e) {
      debugPrint('Prism auth: username check skipped ($e)');
    }

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final name = _capitalise(uname);
      try {
        await cred.user!.updateDisplayName(name);
      } catch (_) {}
      await _afterLogin(cred.user!, name: name, username: uname);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    currentUser = null;
    await _clearCache(await SharedPreferences.getInstance());
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
  }

  Future<void> updateName(String name) async {
    final user = currentUser;
    if (user == null) return;
    final updated = user.copyWith(name: name);
    await _setUser(updated);
    try {
      await _auth.currentUser?.updateDisplayName(name);
    } catch (_) {}
    unawaited(_saveProfile(updated));
  }

  // ─────────────────────────── Contacts ───────────────────────────

  /// Finds the user ID of the person with this email (for Add contact).
  /// Needs internet: it searches the `users` collection in Firestore.
  Future<String> lookupUserId(String email) async {
    final e = email.trim().toLowerCase();
    if (!e.contains('@')) {
      throw const AuthException('Enter a valid email address.');
    }
    try {
      final q = await _users
          .where('email', isEqualTo: e)
          .limit(1)
          .get(const GetOptions(source: Source.server))
          .timeout(_timeout);
      if (q.docs.isEmpty) {
        throw const AuthException(
            'No Prism account uses that email yet. Ask them to sign up first.');
      }
      return q.docs.first.id;
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw const AuthException(
          'No connection. Connect to the internet to find a new contact.');
    } catch (err) {
      debugPrint('Prism auth: lookup failed ($err)');
      throw const AuthException(
          'Could not look up that email. Check your internet connection.');
    }
  }

  // ─────────────────────────── Internals ───────────────────────────

  Future<void> _afterLogin(User fu, {String? name, String? username}) async {
    final email = (fu.email ?? '').toLowerCase();

    // Sign in: use the profile already saved on this phone (instant).
    // The server copy is fetched in the background, so login never waits
    // for the database. A brand-new account (register passes a name) has
    // no profile yet, so it is saved straight away.
    Map<String, dynamic>? data;
    if (name == null) {
      try {
        data = (await _users
                .doc(fu.uid)
                .get(const GetOptions(source: Source.cache)))
            .data();
      } catch (_) {
        // Not on this phone yet: the background refresh gets it.
      }
    }

    final user = PrismUser(
      uid: fu.uid,
      peerId: (data?['peerId'] as String?) ?? _peerIdFor(fu.uid),
      name: name ??
          (data?['name'] as String?) ??
          fu.displayName ??
          _capitalise(_handle(email)),
      username: username ?? (data?['username'] as String?) ?? _handle(email),
      email: email,
    );
    await _setUser(user);

    if (name != null) {
      // New account: create the profile in the background. If it can't
      // reach Firebase now, the write is queued and the next app start
      // checks it reached the server.
      unawaited(_saveProfile(user, isNew: true));
    } else {
      // Existing account: get the latest from the server in the background
      // (it also re-creates the profile if it is missing there).
      unawaited(_refreshProfile());
    }
  }

  Future<void> _refreshProfile() async {
    final user = currentUser;
    if (user == null) return;
    try {
      // Ask the SERVER (not the phone's copy), so a profile that never
      // reached Firebase is noticed and saved again.
      final snap = await _users
          .doc(user.uid)
          .get(const GetOptions(source: Source.server))
          .timeout(_timeout);
      final data = snap.data();
      if (data == null) {
        debugPrint('Prism auth: profile missing on server, saving it');
        await _saveProfile(user, isNew: true);
        return;
      }
      if (currentUser?.uid != user.uid) return; // logged out meanwhile
      await _setUser(PrismUser(
        uid: user.uid,
        peerId: (data['peerId'] as String?) ?? user.peerId,
        name: (data['name'] as String?) ?? user.name,
        username: (data['username'] as String?) ?? user.username,
        email: user.email,
      ));
    } catch (e) {
      debugPrint('Prism auth: profile refresh skipped ($e)');
    }
  }

  Future<void> _saveProfile(PrismUser u, {bool isNew = false}) async {
    try {
      await _users.doc(u.uid).set({
        'uid': u.uid,
        'name': u.name,
        'username': u.username,
        'email': u.email,
        'peerId': u.peerId,
        'updatedAt': FieldValue.serverTimestamp(),
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(_saveTimeout);
      debugPrint('Prism auth: profile saved');
    } on FirebaseException catch (e) {
      // Rejected by Firebase (e.g. security rules): not queued, so log it.
      debugPrint('Prism auth: profile save FAILED (${e.code}: ${e.message})');
    } catch (e) {
      // Offline: Firestore keeps the write and sends it when back online.
      debugPrint('Prism auth: profile save queued ($e)');
    }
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

  Future<void> _clearCache(SharedPreferences p) async {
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

  /// Friendly error messages for Firebase error codes.
  static String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address looks wrong.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Try signing in.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a minute and try again.';
      case 'network-request-failed':
        return 'No internet connection. Connect and try again.';
      case 'operation-not-allowed':
        return 'Email sign-in is not enabled in Firebase.';
      default:
        return e.message ?? 'Something went wrong (${e.code}).';
    }
  }

  // Mesh peer ID made from the uid until KeyService exists.
  static String _peerIdFor(String uid) => const Uuid()
      .v5(Namespace.url.value, 'prism-peer:$uid')
      .replaceAll('-', '')
      .substring(0, 16);

  static String _handle(String email) => email.split('@').first;

  static String _capitalise(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
