import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:crypto/crypto.dart';

class DBHelper {
  // Prevent double DB open
  static Future<Database>? _dbFuture;

  static Future<Database> get db {
    _dbFuture ??= _initDB();
    return _dbFuture!;
  }

  // ================= INIT DB =================
  static Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'JinnTVApp.db');

    print('📂 DB PATH: $path');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // SESSION TABLE
        await db.execute('''
          CREATE TABLE session(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            email TEXT,
            login_time TEXT
          )
        ''');

        // LOGS TABLE
        await db.execute('''
          CREATE TABLE logs(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            message TEXT,
            created_at TEXT
          )
        ''');

        // USERS TABLE
        await db.execute('''
          CREATE TABLE users(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_name TEXT,
            user_email TEXT UNIQUE,
            password TEXT,
            phone TEXT,
            join_date TEXT,
            created_at TEXT
          )
        ''');
      },
    );
  }

  // ================= PASSWORD =================
  static String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  // ================= SESSION =================
  static Future<void> saveSession(String email) async {
    final database = await db;
    await database.delete('session');
    await database.insert('session', {
      'email': email,
      'login_time': DateTime.now().toIso8601String(),
    });
  }

  static Future<bool> isLoggedIn() async {
    final database = await db;
    final res = await database.query('session', limit: 1);
    return res.isNotEmpty;
  }

  static Future<void> logout() async {
    final database = await db;
    await database.delete('session');
  }

  // ================= USERS =================
  static Future<void> addUser({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    final database = await db;
    await database.insert(
      'users',
      {
        'user_name': name,
        'user_email': email,
        'password': _hashPassword(password),
        'phone': phone,
        'join_date': DateTime.now().toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<bool> validateUser(String email, String password) async {
    final database = await db;
    final res = await database.query(
      'users',
      where: 'user_email = ? AND password = ?',
      whereArgs: [email, _hashPassword(password)],
      limit: 1,
    );
    return res.isNotEmpty;
  }

  // ================= LOGS =================
  static Future<void> addLog(String message) async {
    final database = await db;
    await database.insert('logs', {
      'message': message,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
}
