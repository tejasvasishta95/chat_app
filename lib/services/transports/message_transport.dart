import '../../models/message.dart';

/// A way of delivering messages: the internet (Firebase) or the
/// Bluetooth mesh. MessageService tries the available ones in order.
///
/// To receive messages, a transport calls
///   MessageService.instance.receive(message, senderName: ...)
/// and to report receipts (✓✓ delivered / read) it calls
///   MessageService.instance.updateStatus(messageId, MessageStatus.delivered)
abstract class MessageTransport {
  /// DeliveryRoute.internet or DeliveryRoute.mesh
  String get route;

  /// Can this transport send right now?
  /// (internet: online and signed in; mesh: at least one nearby phone)
  Future<bool> isAvailable();

  /// Start listening for incoming messages. Called once after login.
  Future<void> start();

  /// Stop listening (called on logout).
  Future<void> stop();

  /// Hand the message over for delivery.
  /// Return true if it was accepted (server saved it / mesh packet sent),
  /// false to leave it pending so it is retried later.
  Future<bool> send(Message message);
}
