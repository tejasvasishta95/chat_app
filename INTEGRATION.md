# Prism – how to connect your part

The mobile app (screens, local database, settings) is done. Backend and
Bluetooth code plug into **three files**. You do **not** need to change any
screen.

```
Screens ──► MessageService ──► LocalDb (phone database, saved first)
                 │
                 ├──► InternetTransport   ← backend team
                 └──► MeshTransport       ← Bluetooth team
AuthService (login)                       ← backend team
```

## Backend team

### 1. Login – `lib/services/auth_service.dart`
Replace the inside of `signIn`, `register`, `signOut` with Firebase Auth.
- `PrismUser.uid` = Firebase `uid`
- Throw `AuthException('message')` on errors (the screen shows it)
- Keep the method names

### 2. Online messages – `lib/services/transports/internet_transport.dart`
- `send(message)` → write `message.toJson()` to
  `chats/{chatId}/messages/{message.id}` (use the message ID as the
  document ID so retries never duplicate). Return `true` when saved.
- `start()` → listen for messages where `receiverId == my uid`; for each:
  `MessageService.instance.receive(Message.fromJson(data), senderName: ...)`
- Receipts → `MessageService.instance.updateStatus(id, MessageStatus.delivered)`
- Set `InternetTransport.connected = true` when it works.

## Bluetooth team

### `lib/services/transports/mesh_transport.dart`
- `start()` → advertise + scan (check `PermissionService.offlineReady()` first)
- `send(message)` → build a packet (ID, sender, receiver, TTL 7, encrypted
  body, signature) and send it to nearby phones; return `true` if any took it.
- Incoming packet for me → `MessageService.instance.receive(message, senderName: ...)`
  and send an ACK. Not for me → TTL − 1 and forward. Drop already-seen IDs.
- ACK for my message → `MessageService.instance.updateStatus(id, MessageStatus.delivered)`
- New phone connected → `MessageService.instance.retryPending()`
- Nearby devices list for the UI: `lib/screens/offline_screen.dart` (`_toggle`, `_devices`)
- Set `MeshTransport.connected = true` when it works.

## Shared rules (already handled by the app)
| Rule | Where |
|---|---|
| Message saved on the phone first, status 🕒 pending | `MessageService.send` |
| Online → internet first; offline → mesh first | `MessageService._deliver` |
| Pending messages retried when internet returns | `MessageService.retryPending` |
| Same message ID never shown twice | `LocalDb.insertMessage` / `MessageService.receive` |
| Same chat ID on both phones: both user IDs sorted + joined | `Chat.idFor` |
| Internet on/off | `ConnectivityService.instance.isOnline` |

## Message fields (`lib/models/message.dart`)
`id, chatId, senderId, receiverId, body, createdAt, status, via, synced`
- `status`: `pending → sent → delivered → read` (or `failed`)
- `via`: `internet`, `mesh` or `gateway`
- JSON for Firestore: `toJson()` / `fromJson()`
