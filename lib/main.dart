import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'Screens/login.dart';
import 'Screens/app_shell.dart'; 

import 'controllers/theme_controller.dart';
import 'db/db_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // For Firebase Sarfaraz
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // For Desktop SQLite (macOS / Windows / Linux) Sarfaraz
  if (!kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  bool loggedIn = false;

  // For Session check (not for web) Sarfaraz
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
      debugShowCheckedModeBanner: false,
      title: 'Jinn TV',

      // For Theme support Sarfaraz
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      themeMode: theme.themeMode,

      // For Routing Sarfaraz
      home: isLoggedIn ? const AppShell() : const LoginScreen(),
    );
  }
}
