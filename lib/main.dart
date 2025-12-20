import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import 'Screens/home.dart';
import 'Screens/login.dart';
import 'db/db_helper.dart';
import 'controllers/theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool loggedIn = false;

  if (!kIsWeb) {
    loggedIn = await DBHelper.isLoggedIn();
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeController(), // 🔥 YAHAN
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

      // 🔥 AUTO + SESSION WISE
      themeMode: theme.themeMode,

      // 🌞 LIGHT
      theme: ThemeData(
        brightness: Brightness.light,
      ),

      // 🌙 DARK (DEFAULT)
      darkTheme: ThemeData(
        brightness: Brightness.dark,
      ),

      home: isLoggedIn ? const HomeScreen() : LoginScreen(),
    );
  }
}
