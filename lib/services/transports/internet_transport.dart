import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/message.dart';
import '../auth_service.dart';
import '../connectivity_service.dart';
import '../message_service.dart';
import 'message_transport.dart';

/// Sends and receives messages through the server (Firebase Firestore).
///
/// Layout (one inbox per user, so no extra indexes are needed):
///   users/{receiverUid}/inbox/{messageId}    ← message.toJson() + senderName
///   users/{senderUid}/receipts/{messageId}   ← {status: 'delivered'}
///
/// Sending:   write the message into the receiver's inbox (message.id is the
///            document ID, so a re-send never creates duplicates).
/// Receiving: listen to my own inbox; save each message on the phone, send
///            a "delivered" receipt to the sender, then delete it from the
///            server (the phone's database is the real copy).
/// Receipts:  listen to my receipts; turn ✓ into ✓✓, then delete them.
class InternetTransport implements MessageTransport {
  /// Firebase delivery is built in, so this transport is on.
  static bool connected = true;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _inboxSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _receiptSub;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _inbox(String uid) =>
      _db.collection('users').doc(uid).collection('inbox');

  CollectionReference<Map<String, dynamic>> _receipts(String uid) =>
      _db.collection('users').doc(uid).collection('receipts');

  @override
  String get route => DeliveryRoute.internet;

  @override
  Future<bool> isAvailable() async =>
      connected &&
      AuthService.instance.currentUser != null &&
      ConnectivityService.instance.isOnline.value;

  @override
  Future<void> start() async {
    final me = AuthService.instance.currentUser?.uid;
    if (me == null) return;
    await stop();

    _inboxSub = _inbox(me).snapshots().listen(
      (snap) {
        for (final change in snap.docChanges) {
          if (change.type == DocumentChangeType.added) {
            unawaited(_onIncoming(me, change.doc));
          }
        }
      },
      onError: (Object e) => debugPrint('Prism internet: inbox error ($e)'),
    );

    _receiptSub = _receipts(me).snapshots().listen(
      (snap) {
        for (final change in snap.docChanges) {
          if (change.type == DocumentChangeType.added) {
            unawaited(_onReceipt(change.doc));
          }
        }
      },
      onError: (Object e) => debugPrint('Prism internet: receipts error ($e)'),
    );
    debugPrint('Prism internet: listening for messages');
  }

  @override
  Future<void> stop() async {
    await _inboxSub?.cancel();
    await _receiptSub?.cancel();
    _inboxSub = null;
    _receiptSub = null;
  }

  @override
  Future<bool> send(Message message) async {
    final me = AuthService.instance.currentUser;
    if (me == null || message.receiverId.isEmpty) return false;
    final ref = _inbox(message.receiverId).doc(message.id);
    final data = {
      ...message.toJson(),
      'status': MessageStatus.sent,
      'via': DeliveryRoute.internet,
      'senderName': me.name,
      'sentAt': FieldValue.serverTimestamp(),
    };
    try {
      await ref.set(data).timeout(const Duration(seconds: 15));
      debugPrint('Prism internet: sent ${message.id}');
      return true;
    } on TimeoutException {
      // Firestore keeps the write and sends it when the connection is
      // good again, so the message is on its way.
      debugPrint('Prism internet: send queued ${message.id}');
      return true;
    } on FirebaseException catch (e) {
      debugPrint('Prism internet: send FAILED (${e.code}: ${e.message})');
      return false;
    }
  }

  /// Gateway: a phone with internet uploads a mesh message it is relaying
  /// for someone else into the receiver's inbox.
  Future<bool> forwardAsGateway(Message message, String? senderName) async {
    final me = AuthService.instance.currentUser;
    if (me == null || message.receiverId.isEmpty) return false;
    try {
      await _inbox(message.receiverId).doc(message.id).set({
        ...message.toJson(),
        'status': MessageStatus.sent,
        'via': DeliveryRoute.gateway,
        'senderName': senderName ?? '',
        'gateway': me.uid,
        'sentAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 15));
      return true;
    } on TimeoutException {
      return true; // queued by Firestore
    } catch (e) {
      debugPrint('Prism internet: gateway upload FAILED ($e)');
      return false;
    }
  }

  // ─────────────────────────── Internals ───────────────────────────

  Future<void> _onIncoming(
      String me, DocumentSnapshot<Map<String, dynamic>> doc) async {
    final data = doc.data();
    if (data == null) return;
    try {
      final message = Message.fromJson(data);
      await MessageService.instance
          .receive(message, senderName: data['senderName'] as String?);
      debugPrint('Prism internet: received ${message.id}');

      // Tell the sender it arrived (✓✓), then clean up the server copy.
      await _receipts(message.senderId).doc(message.id).set({
        'messageId': message.id,
        'by': me,
        'status': MessageStatus.delivered,
        'at': FieldValue.serverTimestamp(),
      });
      await doc.reference.delete();
    } catch (e) {
      debugPrint('Prism internet: could not handle incoming message ($e)');
    }
  }

  Future<void> _onReceipt(DocumentSnapshot<Map<String, dynamic>> doc) async {
    final data = doc.data();
    if (data == null) return;
    try {
      await MessageService.instance.updateStatus(
        doc.id,
        (data['status'] as String?) ?? MessageStatus.delivered,
        via: DeliveryRoute.internet,
        synced: true,
      );
      await doc.reference.delete();
    } catch (e) {
      debugPrint('Prism internet: could not handle receipt ($e)');
    }
  }
}
