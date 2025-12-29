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
    final path = join(dbPath, 'JinnTVApp_news.db');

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
            userid TEXT,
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

        // users_signup  TABLE
        await db.execute('''
          CREATE TABLE users_signup(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_name TEXT,
            user_email TEXT UNIQUE,
            password TEXT,
            phone TEXT,
            join_date TEXT,
            created_at TEXT
          )
        ''');

  // users table
// await db.execute('DROP TABLE IF EXISTS users');

await db.execute('''
CREATE TABLE users_logins (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  userid TEXT UNIQUE,
  user_login TEXT,
  user_pass TEXT,
  user_nicename TEXT,
  user_email TEXT,
  user_url TEXT,
  user_registered TEXT,
  user_activation_key TEXT,
  user_status TEXT,
  display_name TEXT,
  user_role TEXT,
  status TEXT
)
''');




      },
    );
  }

  // ================= User =================
 static Future<void> addUsers({
  required String userid,
  required String username,
  required String password,
  required String email,
  required String user_registered,
  required String displayName,
  required String userRole,
  required String status,
}) async {
  final database = await db;

await database.insert(
  'users_logins',
  {
    'userid': userid,
    'user_nicename': username,
    'user_pass': _hashPassword(password),
    'user_email': email,
    'display_name': displayName,
    'user_registered': user_registered,
    'user_role': userRole,
    'status': status,
    'user_status': '0',
  },
  conflictAlgorithm: ConflictAlgorithm.replace,
);

}

  // ================= PASSWORD =================
  static String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  // ================= SESSION =================
  // static Future<void> saveSession(String email) async {
  //   final database = await db;
  //   await database.delete('session');
  //   await database.insert('session', {
  //     'email': email,
  //     'login_time': DateTime.now().toIso8601String(),
  //   });
  // }

  static Future<void> saveSession({
  required String userid,
  required String email,
}) async {
  final database = await db;

  // Sirf 1 active session
  await database.delete('session');

  await database.insert('session', {
    'userid': userid,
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

  // ================= users_signup =================
  static Future<void> addusers_signup({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    final database = await db;
    await database.insert(
      'users_signup',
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


static Future<Map<String, dynamic>?> fetchUser(String userId) async {
      final database = await db;
  final result = await database.query(
    'users_logins',
    where: 'userid = ?',
    whereArgs: [userId],
    limit: 1,
  );

  if (result.isNotEmpty) {
    return result.first;
  }
  return null;
}

  // ================= API LOGS (MERGE) =================
  static Future<void> addApiLog({
    required String endpoint,
    required int statusCode,
    Map<String, dynamic>? req,
    dynamic res,
  }) async {
    final payload = {
      "type": "api",
      "endpoint": endpoint,
      "statusCode": statusCode,
      "req": req,
      "res": res,
      "ts": DateTime.now().toIso8601String(),
    };

    // logs.message is TEXT, so store as JSON string
    await addLog(jsonEncode(payload));
  }

  static Future<List<Map<String, dynamic>>> fetchLogs({int limit = 200}) async {
    final database = await db;
    return database.query(
      'logs',
      orderBy: 'id DESC',
      limit: limit,
    );
  }


  static Future<bool> validateUser(String email, String password) async {
    final database = await db;
    final res = await database.query(
      'users_signup',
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
