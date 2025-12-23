import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static Database? _db;

  static Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  static Future<Database> _initDB() async {
  final path = join(await getDatabasesPath(), 'JnnTVApp.db');
    print('📂 DB PATH: $path');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE session(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            email TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE logs(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            message TEXT,
            created_at TEXT
          )
        ''');

           await db.execute('''
          CREATE TABLE users(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            UserName TEXT,
            UserEmail TEXT,
            Password TEXT,
            Phone TEXT,
            joinDate TEXT,
            V TEXT,
            W TEXT,
            S TEXT,
            A TEXT,
            B TEXT,
            C TEXT,
            created_at TEXT

          )
        ''');
      },
    );
  }

  // ================= SESSION =================

  static Future<void> saveSession(String email) async {
    final database = await db;
    await database.delete('session');
    await database.insert('session', {'email': email});
  }

  static Future<bool> isLoggedIn() async {
    final database = await db;
    final res = await database.query('session');
    return res.isNotEmpty;
  }

  static Future<void> logout() async {
    final database = await db;
    await database.delete('session');
  }

  // ================= LOGS =================

  static Future<void> addLog(String message) async {
    final database = await db;
    await database.insert('logs', {
      'message': message,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

    static Future<void> addusers(String name,String email,String password,String phone) async {
    final database = await db;
    await database.insert('users', {
      'UserName': name,
      'UserEmail': email,
      'Password': password,
      'Phone': phone,
      'joinDate': DateTime.now().toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }
}
