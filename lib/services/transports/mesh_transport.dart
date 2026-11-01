import '../../models/message.dart';
import 'message_transport.dart';

/// Sends and receives messages phone-to-phone over Bluetooth (the mesh).
///
/// ┌─────────────────────── BLUETOOTH TEAM ───────────────────────┐
/// │ Fill in this class (BLE or Nearby Connections, see the PDF).  │
/// │                                                               │
/// │ send():   turn the message into a mesh packet (ID, sender,    │
/// │           receiver, TTL = 7, encrypted body, signature) and   │
/// │           send it to nearby phones; return true if at least   │
/// │           one phone took it.                                  │
/// │ start():  start advertising + scanning. For every packet:     │
/// │             • drop it if its ID was already seen              │
/// │             • if it is for me → MessageService.instance       │
/// │                 .receive(message, senderName: ...)            │
/// │                 and send an ACK back                          │
/// │             • otherwise TTL − 1 and forward it                │
/// │           For ACKs of my messages call                        │
/// │             MessageService.instance.updateStatus(id,          │
/// │               MessageStatus.delivered)                        │
/// │ Call MessageService.instance.retryPending() when a new phone  │
/// │ connects, so waiting messages go out.                         │
/// │ Set [connected] to true once it works.                        │
/// └──────────────────────────────────────────────────────────────┘
class MeshTransport implements MessageTransport {
  /// Set to true when the Bluetooth code above is filled in.
  static bool connected = false;

  @override
  String get route => DeliveryRoute.mesh;

  @override
  Future<bool> isAvailable() async {
    // TODO(bluetooth): return true when at least one nearby phone is connected.
    return connected;
  }

  @override
  Future<void> start() async {
    // TODO(bluetooth): start advertising and scanning.
  }

  @override
  Future<void> stop() async {
    // TODO(bluetooth): stop advertising and scanning.
  }

  @override
  Future<bool> send(Message message) async {
    // TODO(bluetooth): build a packet and send it into the mesh.
    return false;
  }
}
