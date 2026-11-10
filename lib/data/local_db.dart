import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/chat.dart';
import '../models/contact.dart';
import '../models/message.dart';

/// The phone's own database. The UI always reads from here
/// ("offline-first"): messages are saved here first, then delivered.
///
/// Each account has its OWN database file (`chat_<uid>.db`), so different
/// accounts on the same phone never see each other's chats.
/// MessageService opens it after login and closes it on logout.
class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  Completer<Database>? _ready;
  String? _openFor;

  /// Goes up by one whenever a contact is added, changed or removed,
  /// so every screen showing contacts can refresh.
  final ValueNotifier<int> contactsVersion = ValueNotifier<int>(0);

  Future<Database> get db {
    final ready = _ready;
    if (ready == null) {
      throw StateError('LocalDb is not open. Call openFor(uid) after login.');
    }
    return ready.future;
  }

  // Version 2 adds receiver_id, via, synced (messages) and peer_id (chats).
  // Version 3 adds the contacts table.
  static const _version = 3;

  /// Open the database of this account (called by MessageService.start).
  Future<void> openFor(String uid) async {
    if (_openFor == uid && _ready != null) return;
    await close();
    _openFor = uid;
    final ready = Completer<Database>();
    _ready = ready;
    try {
      ready.complete(await _open(uid));
    } catch (e, st) {
      ready.completeError(e, st);
      rethrow;
    }
  }

  /// Close the current account's database (called on logout).
  Future<void> close() async {
    final ready = _ready;
    _ready = null;
    _openFor = null;
    contactsVersion.value++; // another account's contacts next
    if (ready == null) return;
    try {
      await (await ready.future).close();
    } catch (_) {}
  }

  Future<Database> _open(String uid) async {
    final dir = await getDatabasesPath();
    final safeUid = uid.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final path = join(dir, 'chat_$safeUid.db');

    // One-time move: older app versions kept ONE shared chat.db.
    // The first account to open after the update takes it over.
    final legacyPath = join(dir, 'chat.db');
    var adoptedLegacy = false;
    if (!await File(path).exists() && await File(legacyPath).exists()) {
      await File(legacyPath).rename(path);
      adoptedLegacy = true;
    }

    final database = await openDatabase(
      path,
      version: _version,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE chats(
            id TEXT PRIMARY KEY,
            peer_id TEXT NOT NULL DEFAULT '',
            name TEXT NOT NULL,
            last_message TEXT NOT NULL DEFAULT '',
            updated_at INTEGER NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE messages(
            id TEXT PRIMARY KEY,
            chat_id TEXT NOT NULL,
            sender_id TEXT NOT NULL,
            receiver_id TEXT NOT NULL DEFAULT '',
            body TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            status TEXT NOT NULL,
            via TEXT NOT NULL DEFAULT '',
            synced INTEGER NOT NULL DEFAULT 0
          )''');
        await db.execute(
            'CREATE INDEX idx_messages_chat ON messages(chat_id, created_at)');
        await _createContacts(db);
      },
      // Upgrades an existing phone database without losing any messages.
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
              "ALTER TABLE chats ADD COLUMN peer_id TEXT NOT NULL DEFAULT ''");
          await db.execute(
              "ALTER TABLE messages ADD COLUMN receiver_id TEXT NOT NULL DEFAULT ''");
          await db.execute(
              "ALTER TABLE messages ADD COLUMN via TEXT NOT NULL DEFAULT ''");
          await db.execute(
              'ALTER TABLE messages ADD COLUMN synced INTEGER NOT NULL DEFAULT 0');
        }
        if (oldVersion < 3) {
          await _createContacts(db);
        }
      },
    );

    if (adoptedLegacy) {
      // Old versions could only send, never receive, so every message
      // that isn't from a known contact was sent by this user.
      await database.rawUpdate(
        "UPDATE messages SET sender_id = ? WHERE sender_id NOT IN "
        "(SELECT peer_id FROM chats WHERE peer_id != '')",
        [uid],
      );
    }
    return database;
  }

  static Future<void> _createContacts(Database db) async {
    await db.execute('''
      CREATE TABLE contacts(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL DEFAULT '',
        added_at INTEGER NOT NULL
      )''');
  }

  // ─────────── Contacts ────────────

  Future<List<Contact>> getContacts() async {
    final rows = await (await db)
        .query('contacts', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(Contact.fromMap).toList();
  }

  /// Adds the contact, or updates the name if they are already saved.
  Future<void> saveContact(Contact contact) async {
    await (await db).insert('contacts', contact.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    // Keep the chat name in sync with the contact name.
    await (await db).update('chats', {'name': contact.name},
        where: 'peer_id = ?', whereArgs: [contact.id]);
    contactsVersion.value++;
  }

  Future<void> deleteContact(String id) async {
    await (await db).delete('contacts', where: 'id = ?', whereArgs: [id]);
    contactsVersion.value++;
  }

  // ───────────── Chats ─────────────

  Future<List<Chat>> getChats() async {
    final rows = await (await db).query('chats', orderBy: 'updated_at DESC');
    return rows.map(Chat.fromMap).toList();
  }

  Future<Chat?> getChat(String id) async {
    final rows = await (await db)
        .query('chats', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Chat.fromMap(rows.first);
  }

  /// Adds the chat if it doesn't exist yet (same ID = same chat).
  Future<void> addChat(Chat chat) async {
    await (await db).insert('chats', chat.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  /// Deletes a chat and all its messages from this phone only.
  Future<void> deleteChat(String chatId) async {
    final d = await db;
    await d.delete('messages', where: 'chat_id = ?', whereArgs: [chatId]);
    await d.delete('chats', where: 'id = ?', whereArgs: [chatId]);
  }

  // ─────────── Messages ────────────

  Future<List<Message>> getMessages(String chatId) async {
    final rows = await (await db).query('messages',
        where: 'chat_id = ?', whereArgs: [chatId], orderBy: 'created_at ASC');
    return rows.map(Message.fromMap).toList();
  }

  Future<Message?> getMessage(String id) async {
    final rows = await (await db)
        .query('messages', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Message.fromMap(rows.first);
  }

  Future<bool> hasMessage(String id) async => await getMessage(id) != null;

  /// Saves a message. The same message ID is ignored, so a message that
  /// arrives by both Bluetooth and internet never appears twice.
  Future<void> insertMessage(Message m) async {
    final d = await db;
    await d.insert('messages', m.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore);
    await d.update(
      'chats',
      {'last_message': m.body, 'updated_at': m.createdAt},
      where: 'id = ? AND updated_at <= ?',
      whereArgs: [m.chatId, m.createdAt],
    );
  }

  /// Changes a message's status / route / synced flag (the ticks).
  Future<void> updateMessage(String id,
      {String? status, String? via, bool? synced}) async {
    final values = <String, Object?>{
      'status': ?status,
      'via': ?via,
      if (synced != null) 'synced': synced ? 1 : 0,
    };
    if (values.isEmpty) return;
    await (await db)
        .update('messages', values, where: 'id = ?', whereArgs: [id]);
  }

  /// My messages that are still waiting to be sent (retried when a
  /// route becomes available).
  Future<List<Message>> getPendingFrom(String senderId) async {
    final rows = await (await db).query('messages',
        where: 'sender_id = ? AND status = ?',
        whereArgs: [senderId, MessageStatus.pending],
        orderBy: 'created_at ASC');
    return rows.map(Message.fromMap).toList();
  }

  /// Messages the server doesn't have yet (for the sync engine).
  Future<List<Message>> getUnsynced() async {
    final rows = await (await db).query('messages',
        where: 'synced = 0', orderBy: 'created_at ASC');
    return rows.map(Message.fromMap).toList();
  }

  /// Old messages were saved with sender "me". Give them the real user ID.
  Future<void> claimLegacyMessages(String myId) async {
    await (await db).update('messages', {'sender_id': myId},
        where: 'sender_id = ?', whereArgs: ['me']);
  }
}
