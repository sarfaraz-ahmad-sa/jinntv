import 'package:flutter/material.dart';
import 'Screens/login.dart';
import 'Screens/ForgotPassword.dart';
import 'Screens/home.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Jinn TV',
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Inter',
      ),
      home: const LoginScreen(),
    //   home: const ForgotPasswordScreen(),
    );
  }
}
