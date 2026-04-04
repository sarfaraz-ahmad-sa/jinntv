// lib/db/db_helper.dart
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';

import '../Screens/home_models.dart';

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
    final path = join(dbPath, 'JinnTV_db.db');

    print('📂 DB PATH: $path');

    return openDatabase(
      path,
      version: 4, // ✅ bump to 4 (playlist added)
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

        // ✅ KV CACHE (HomeBundle cache-first)
        await _createKvCache(db);

        // ✅ PLAYLIST (user-wise)
        await _createPlaylist(db);

        // LOGS TABLE
        await db.execute('''
          CREATE TABLE logs(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            message TEXT,
            created_at TEXT
          )
        ''');

        // Categorylogs TABLE
        await db.execute('''
          CREATE TABLE Categorylogs(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            message TEXT,
            created_at TEXT
          )
        ''');

        // users_signup TABLE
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

        // users_logins TABLE
        await db.execute('''
          CREATE TABLE users_logins (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            userid TEXT UNIQUE,
            user_login TEXT,
            user_pass TEXT,
            user_nicename TEXT,
            phoneno TEXT,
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
      onUpgrade: (db, oldVersion, newVersion) async {
        // If coming from old DB, ensure kv_cache exists
        if (oldVersion < 3) {
          await _createKvCache(db);
        }
        // ✅ playlist exists
        if (oldVersion < 4) {
          await _createPlaylist(db);
        }
      },
    );
  }

  static Future<void> _createKvCache(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS kv_cache(
        cache_key TEXT PRIMARY KEY,
        json TEXT,
        saved_at INTEGER,
        ttl_seconds INTEGER
      )
    ''');
  }

  // ================= PLAYLIST (USER-WISE) =================

  static Future<void> _createPlaylist(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS playlist(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        video_id TEXT NOT NULL,
        title TEXT,
        thumb TEXT,
        youtube_id TEXT,
        mp4_url TEXT,
        created_at INTEGER,
        UNIQUE(user_id, video_id)
      )
    ''');
  }

  /// ✅ current user id (userid preferred; fallback email; else 'guest')
  static Future<String> currentUserId() async {
    final s = await getSession();
    if (s == null) return 'guest';

    final uid = (s['userid'] ?? '').toString().trim();
    if (uid.isNotEmpty) return uid;

    final email = (s['email'] ?? '').toString().trim();
    if (email.isNotEmpty) return email;

    return 'guest';
  }

  static Future<bool> addToPlaylist({
    required String userId,
    required String videoId,
    required String title,
    required String thumb,
    String? youtubeId,
    String? mp4Url,
  }) async {
    final database = await db;
    final now = DateTime.now().millisecondsSinceEpoch;

    final res = await database.insert(
      'playlist',
      {
        'user_id': userId,
        'video_id': videoId,
        'title': title,
        'thumb': thumb,
        'youtube_id': youtubeId ?? '',
        'mp4_url': mp4Url ?? '',
        'created_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore, // ✅ avoid duplicates
    );

    return res > 0; // false => already exists
  }

  static Future<void> removeFromPlaylist({
    required String userId,
    required String videoId,
  }) async {
    final database = await db;
    await database.delete(
      'playlist',
      where: 'user_id = ? AND video_id = ?',
      whereArgs: [userId, videoId],
    );
  }

  static Future<bool> isInPlaylist({
    required String userId,
    required String videoId,
  }) async {
    final database = await db;
    final rows = await database.query(
      'playlist',
      columns: ['id'],
      where: 'user_id = ? AND video_id = ?',
      whereArgs: [userId, videoId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  static Future<List<Map<String, dynamic>>> getPlaylist(String userId) async {
    final database = await db;
    return database.query(
      'playlist',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
  }

  // ================= HOME BUNDLE CACHE (KV) =================

  static Future<void> setCachedBundle(
    String key,
    HomeBundle bundle, {
    required int ttlSeconds,
  }) async {
    final database = await db;
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    await database.insert(
      'kv_cache',
      {
        'cache_key': key,
        // ✅ store full original-like json (ok/message/data)
        'json': jsonEncode(bundle.toJson()),
        'saved_at': nowMs,
        'ttl_seconds': ttlSeconds,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<HomeBundle?> getCachedBundle(String key) async {
    final database = await db;

    final rows = await database.query(
      'kv_cache',
      where: 'cache_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final row = rows.first;
    final jsonStr = (row['json'] ?? '').toString();
    if (jsonStr.trim().isEmpty) return null;

    final decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic>) return null;

    // We ignore TTL here intentionally (cache-first feel)
    // Repo decides whether to refresh in background.
    return HomeBundle.fromJson(decoded);
  }

  // ================= CATALOG CACHE (KV) =================

  static Future<void> setCachedCatalog(
    String key,
    CatalogResponse resp, {
    required int ttlSeconds,
  }) async {
    final database = await db;
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    await database.insert(
      'kv_cache',
      {
        'cache_key': key,
        'json': jsonEncode(resp.toJson()),
        'saved_at': nowMs,
        'ttl_seconds': ttlSeconds,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<CatalogResponse?> getCachedCatalog(String key) async {
    final database = await db;

    final rows = await database.query(
      'kv_cache',
      where: 'cache_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final jsonStr = (rows.first['json'] ?? '').toString();
    if (jsonStr.trim().isEmpty) return null;

    final decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic>) return null;

    return CatalogResponse.fromJson(decoded);
  }

  static Future<void> deleteCacheKey(String key) async {
    final database = await db;
    await database.delete('kv_cache', where: 'cache_key = ?', whereArgs: [key]);
  }

  // ================= PASSWORD =================
  static String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  // ================= User =================
static Future<void> addUsers({
  required String userid,
  required String username,
  required String password,
  required String email,
  String phoneno = '',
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
      'phoneno': phoneno,
      'display_name': displayName,
      'user_registered': user_registered,
      'user_role': userRole,
      'status': status,
      'user_status': '0',
    },
    conflictAlgorithm: ConflictAlgorithm.replace,
  );
}

  // ================= SESSION =================
  static Future<void> saveSession({
    required String userid,
    required String email,
  }) async {
    final database = await db;

    // sirf 1 active session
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

  static Future<String?> getActiveUserId() async {
    final database = await db;
    final res = await database.query('session', limit: 1);
    if (res.isEmpty) return null;

    final v = (res.first['userid'] ?? '').toString().trim();
    return v.isEmpty ? null : v;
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

static Future<Map<String, dynamic>?> fetchUser(String userId) async {
  final database = await db;

  final rows = await database.query(
    'users_logins',
    where: 'userid = ?',
    whereArgs: [userId],
    limit: 1,
  );

  if (rows.isEmpty) return null;

  final r = rows.first;

  return {
    "userid": (r['userid'] ?? '').toString(),
    "name": (r['display_name'] ?? r['user_nicename'] ?? '').toString(),
    "email": (r['user_email'] ?? '').toString(),
    "phoneno": (r['phoneno'] ?? '').toString(),
    "role": (r['user_role'] ?? '').toString(),
    "status": (r['status'] ?? '').toString(),
    "user_registered": (r['user_registered'] ?? '').toString(),
  };
}

// db_helper.dart mein add karo
static String? _youtubeApiKey; // in-memory cache

static Future<String?> getYoutubeApiKey() async {
  if (_youtubeApiKey != null) return _youtubeApiKey;

  final userId = await getActiveUserId();
  if (userId == null) return null;

  try {
    final res = await http.post(
      Uri.parse('https://jinntv.com/api_forApp/get_app_config.php'),
      body: {'user_id': userId},
    ).timeout(const Duration(seconds: 8));

    final decoded = jsonDecode(res.body);
    if (decoded is Map && decoded['ok'] == true) {
      _youtubeApiKey = decoded['data']['youtube_api_key']?.toString();
      return _youtubeApiKey;
    }
  } catch (_) {}

  return null;
}

  // ================= LOGS =================
  static Future<void> addLog(String message) async {
    final database = await db;
    await database.insert('logs', {
      'message': message,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<void> categorylogs(String message) async {
    final database = await db;
    await database.insert('Categorylogs', {
      'message': message,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<List<Map<String, dynamic>>> fetchLogs({int limit = 200}) async {
    final database = await db;
    return database.query(
      'logs',
      orderBy: 'id DESC',
      limit: limit,
    );
  }

  static Future<Map<String, dynamic>?> getSession() async {
    final database = await db;
    final res = await database.query('session', limit: 1);
    if (res.isEmpty) return null;
    return res.first;
  }

  static Future<int?> getUserIdInt() async {
    final s = await getActiveUserId(); // already exists, returns String?
    if (s == null) return null;
    final v = s.trim();
    if (v.isEmpty) return null;
    return int.tryParse(v);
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

    await addLog(jsonEncode(payload));
  }
static Future<void> updateUserProfile({
  required String userId,
  required String name,
  required String phone,
  required String email,
}) async {
  final database = await db;

  // 1) API update first
  final uri = Uri.parse('https://jinntv.com/php_scripts/data.php');

  final response = await http.post(
    uri,
    body: {
      'profile_update': '1',
      'user_id': userId,
      'fullname': name,
      'email': email,
      'phoneno': phone,
    },
  );

  await addLog(
    'Profile update API status: ${response.statusCode}, body: ${response.body}',
  );

  if (response.statusCode != 200) {
    throw Exception('Server error: ${response.statusCode}');
  }

  dynamic decoded;
  try {
    decoded = jsonDecode(response.body);
  } catch (e) {
    throw Exception('Invalid server response: ${response.body}');
  }

  if (decoded is! Map || decoded['success'] != true) {
    throw Exception(decoded['message']?.toString() ?? 'Profile update failed');
  }

  // 2) old login row nikaal lo
  final loginRows = await database.query(
    'users_logins',
    where: 'userid = ?',
    whereArgs: [userId],
    limit: 1,
  );

  String oldEmail = email;
  if (loginRows.isNotEmpty) {
    oldEmail = (loginRows.first['user_email'] ?? email).toString();
  }

  // 3) users_logins update
  await database.update(
    'users_logins',
    {
      'display_name': name,
      'user_email': email,
      'user_nicename': email,
      'user_login': email,
    },
    where: 'userid = ?',
    whereArgs: [userId],
  );

  // 4) session update
  await database.update(
    'session',
    {
      'email': email,
    },
    where: 'userid = ?',
    whereArgs: [userId],
  );

  // 5) users_signup update
  final updated = await database.update(
    'users_signup',
    {
      'user_name': name,
      'user_email': email,
      'phone': phone,
    },
    where: 'user_email = ?',
    whereArgs: [oldEmail],
  );

  if (updated == 0) {
    await database.insert(
      'users_signup',
      {
        'user_name': name,
        'user_email': email,
        'password': '',
        'phone': phone,
        'join_date': DateTime.now().toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  await addLog('Profile updated successfully on API and local DB');
}
}
