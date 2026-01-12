import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../Screens/home_models.dart'; // ✅ required for HomeSectionsResponse / HomeSection / HomeVideoItem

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
    final path = join(dbPath, 'JinnTVApp_newsa.db');

    print('📂 DB PATH: $path');

    return openDatabase(
      path,
      version: 2, // ✅ bumped from 1 -> 2 (for home cache + likes)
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

        // LOGS TABLE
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

        // ✅ NEW: home cache + likes
        await _createHomeCacheTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createHomeCacheTables(db);
        }
      },
    );
  }

  static Future<void> _createHomeCacheTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS home_sections(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        section_key TEXT UNIQUE,
        title TEXT,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS home_videos(
        id INTEGER PRIMARY KEY,
        section_key TEXT,
        slug TEXT,
        title TEXT,
        thumb TEXT,
        youtube_id TEXT,
        mp4_url TEXT,
        episode_heading TEXT,
        season_heading TEXT,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS video_likes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userid TEXT,
        video_id INTEGER,
        liked INTEGER,
        created_at TEXT,
        UNIQUE(userid, video_id)
      )
    ''');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_home_videos_section ON home_videos(section_key)',
    );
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

  // ================= HOME CACHE: SAVE =================
  static Future<void> saveHomeSectionsToCache(HomeSectionsResponse resp) async {
    final database = await db;
    final now = DateTime.now().toIso8601String();

    await database.transaction((txn) async {
      for (final sec in resp.sections) {
        await txn.insert(
          'home_sections',
          {
            'section_key': sec.key,
            'title': sec.title,
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        for (final v in sec.items) {
          await txn.insert(
            'home_videos',
            {
              'id': v.id,
              'section_key': sec.key,
              'slug': v.slug,
              'title': v.title,
              'thumb': v.thumb,
              'youtube_id': v.youtubeId,
              'mp4_url': v.mp4Url,
              'episode_heading': v.episodeHeading,
              'season_heading': v.seasonHeading,
              'updated_at': now,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  // ================= HOME CACHE: READ =================
  static Future<List<Map<String, dynamic>>> fetchCachedSections() async {
    final database = await db;
    return database.query('home_sections', orderBy: 'id ASC');
  }

  static Future<List<Map<String, dynamic>>> fetchCachedVideosBySection(
    String sectionKey, {
    int limit = 30,
  }) async {
    final database = await db;
    return database.query(
      'home_videos',
      where: 'section_key = ?',
      whereArgs: [sectionKey],
      orderBy: 'id DESC',
      limit: limit,
    );
  }

  // ================= LIKES =================
  static Future<void> setLike({
    required String userid,
    required int videoId,
    required bool liked,
  }) async {
    final database = await db;
    await database.insert(
      'video_likes',
      {
        'userid': userid,
        'video_id': videoId,
        'liked': liked ? 1 : 0,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<bool> isLiked(String userid, int videoId) async {
    final database = await db;
    final res = await database.query(
      'video_likes',
      where: 'userid=? AND video_id=? AND liked=1',
      whereArgs: [userid, videoId],
      limit: 1,
    );
    return res.isNotEmpty;
  }
}
