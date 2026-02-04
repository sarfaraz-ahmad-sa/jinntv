import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'firebase_options.dart';

import 'Screens/login.dart';
import 'Screens/app_shell.dart';

import 'controllers/theme_controller.dart';
import 'db/db_helper.dart';

// ✅ Global navigator key for notification routing
final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();

// ✅ Local notifications (for foreground)
final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // background tasks if needed
}

Future<void> _initLocalNotifications() async {
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidInit);

  await _local.initialize(
    initSettings,
    onDidReceiveNotificationResponse: (resp) {
      // ✅ Tap on local notification (foreground display)
      final payload = resp.payload;
      if (payload != null && payload.isNotEmpty) {
        final data = jsonDecode(payload) as Map<String, dynamic>;
        _handleRedirect(data);
      }
    },
  );

  const channel = AndroidNotificationChannel(
    'jinntv_high',
    'JinnTV Notifications',
    description: 'JinnTV push notifications',
    importance: Importance.high,
  );

  await _local
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);
}

Future<void> _initFCM() async {
  // ✅ Only mobile (Android/iOS). Skip web/desktop.
  if (kIsWeb) return;
  if (!(Platform.isAndroid || Platform.isIOS)) return;

  // Permission
  await FirebaseMessaging.instance.requestPermission();

  // Background handler
  FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);

  // Foreground -> show local notification
  FirebaseMessaging.onMessage.listen((RemoteMessage msg) async {
    final title = msg.notification?.title ?? 'JINNTV';
    final body = msg.notification?.body ?? '';

    await _local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'jinntv_high',
          'JinnTV Notifications',
          channelDescription: 'JinnTV push notifications',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(msg.data), // ✅ carries {redirect: "..."}
    );
  });

  // Tap when app in background
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) {
    _handleRedirect(msg.data);
  });

  // Tap when app terminated
  final initial = await FirebaseMessaging.instance.getInitialMessage();
  if (initial != null) {
    _handleRedirect(initial.data);
  }

  // ✅ OPTIONAL: token print (for testing)
  final token = await FirebaseMessaging.instance.getToken();
  debugPrint("FCM TOKEN: $token");
}

/// ✅ Keep it simple now: just route by `redirect`
/// Example expected: "video:123"  OR "url:https://..." OR "category:5"
void _handleRedirect(Map<String, dynamic> data) {
  final redirect = (data['redirect'] ?? '').toString().trim();
  if (redirect.isEmpty) return;

  // TODO: tumhare redirect format ke mutabiq finalize kar denge
  // For now: just open AppShell
  navKey.currentState?.push(
    MaterialPageRoute(builder: (_) => const AppShell()),
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Firebase init (already in your code)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // ✅ local notifications init (mobile only)
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    await _initLocalNotifications();
    await _initFCM();
  }

  // Desktop SQLite (macOS / Windows / Linux)
  if (!kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  bool loggedIn = false;

  // Session check (not for web)
  if (!kIsWeb) {
    loggedIn = await DBHelper.isLoggedIn();
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeController(),
      child: MyApp(isLoggedIn: loggedIn),
    ),
  );
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;
  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();

    return MaterialApp(
      navigatorKey: navKey, // ✅ important
      debugShowCheckedModeBanner: false,
      title: 'Jinn TV',
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      themeMode: theme.themeMode,
      home: isLoggedIn ? const AppShell() : const LoginScreen(),
    );
  }
}
