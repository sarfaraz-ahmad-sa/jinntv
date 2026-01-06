import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'Screens/home.dart';
import 'Screens/login.dart';
import 'controllers/theme_controller.dart';
import 'db/db_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Desktop SQLite (macOS / Windows / Linux)
  if (!kIsWeb &&
      (Platform.isMacOS || Platform.isWindows || Platform.isLinux)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  bool loggedIn = false;

  // ✅ Session check (not for web)
  if (!kIsWeb) {
    loggedIn = await DBHelper.isLoggedIn();
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeController(), // 🔥 Theme Provider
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
      debugShowCheckedModeBanner: false,
      title: 'Jinn TV',

      // 🔥 THEME SUPPORT (Light + Dark)
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      themeMode: theme.themeMode,

      // ✅ ROUTING
      home: isLoggedIn
          ? const HomeScreen()
          : const LoginScreen(),
    );
  }
}
