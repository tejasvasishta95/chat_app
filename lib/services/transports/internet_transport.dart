import '../../models/message.dart';
import '../connectivity_service.dart';
import 'message_transport.dart';

/// Sends and receives messages through the server (Firebase Firestore).
///
/// ┌──────────────────────── BACKEND TEAM ────────────────────────┐
/// │ Fill in this class. Suggested Firestore layout (see PDF):     │
/// │   chats/{chatId}/messages/{messageId}  ← message.toJson()     │
/// │                                                               │
/// │ send():   set the document with message.id as the document ID │
/// │           (so re-sending never creates duplicates), then      │
/// │           return true.                                        │
/// │ start():  listen to messages where receiverId == my uid, and  │
/// │           for each new one call                               │
/// │             MessageService.instance.receive(                  │
/// │               Message.fromJson(doc.data()), senderName: ...)  │
/// │           Also listen for status changes on my messages and   │
/// │           call MessageService.instance.updateStatus(...).     │
/// │ stop():   cancel the listeners.                               │
/// │ Set [connected] to true once it works.                        │
/// └──────────────────────────────────────────────────────────────┘
class InternetTransport implements MessageTransport {
  /// Set to true when the Firebase code above is filled in.
  static bool connected = false;

  @override
  String get route => DeliveryRoute.internet;

  @override
  Future<bool> isAvailable() async =>
      connected && ConnectivityService.instance.isOnline.value;

  @override
  Future<void> start() async {
    // TODO(backend): listen to Firestore for incoming messages.
  }

  @override
  Future<void> stop() async {
    // TODO(backend): cancel Firestore listeners.
  }

  @override
  Future<bool> send(Message message) async {
    // TODO(backend): write message.toJson() to
    // chats/{message.chatId}/messages/{message.id}, encrypted body.
    return false;
  }
}
