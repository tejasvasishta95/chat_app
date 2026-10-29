import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/chat.dart';
import '../models/message.dart';

class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();
  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'chat.db');
    return openDatabase(path, version: 1, onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE chats(
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          last_message TEXT NOT NULL DEFAULT '',
          updated_at INTEGER NOT NULL
        )''');
      await db.execute('''
        CREATE TABLE messages(
          id TEXT PRIMARY KEY,
          chat_id TEXT NOT NULL,
          sender_id TEXT NOT NULL,
          body TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          status TEXT NOT NULL
        )''');
      await db.execute(
          'CREATE INDEX idx_messages_chat ON messages(chat_id, created_at)');
    });
  }

  Future<List<Chat>> getChats() async {
    final rows = await (await db).query('chats', orderBy: 'updated_at DESC');
    return rows.map(Chat.fromMap).toList();
  }

  Future<void> addChat(Chat chat) async {
    await (await db).insert('chats', chat.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<List<Message>> getMessages(String chatId) async {
    final rows = await (await db).query('messages',
        where: 'chat_id = ?', whereArgs: [chatId], orderBy: 'created_at ASC');
    return rows.map(Message.fromMap).toList();
  }

  /// Same message ID is ignored, so duplicates (e.g. from Bluetooth + internet) never appear twice.
  Future<void> insertMessage(Message m) async {
    final d = await db;
    await d.insert('messages', m.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore);
    await d.update('chats', {'last_message': m.body, 'updated_at': m.createdAt},
        where: 'id = ?', whereArgs: [m.chatId]);
  }
}