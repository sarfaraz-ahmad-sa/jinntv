import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'; 
import 'home.dart';
import 'signup.dart';
import 'ForgotPassword.dart';
import '../db/db_helper.dart';
import 'dart:convert';


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();

  static const String loginUrl =
      "https://jinntv.com/login_app.php";

  @override
  void dispose() {
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = emailCtrl.text.trim();
    final password = passCtrl.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Email & Password required")),
      );
      return;
    }

    try {
      final response = await http.post(
        Uri.parse(loginUrl),
        body: {
          'email': email,
          'password': password,
        },
      );

      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("RESPONSE BODY: ${response.body}");

      // if (response.statusCode == 200 && response.body.trim() == "pass") {
        final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['status'] == 'success') {

      final user = data['user'];

        if (!kIsWeb) {


await DBHelper.addUsers(
  userid: user['id'].toString(),
  username: user['name'].toString(),
  password: password, // ← use entered password
  email: user['email'].toString(),
  user_registered: user['user_registered'].toString(),
  displayName: user['display_name'].toString(),
  userRole: user['user_role'].toString(),
  status: user['status'].toString(),
);

          // await DBHelper.saveSession(email,user['id'].toString());
          await DBHelper.saveSession(
  userid: user['id'].toString(),
  email: user['email'].toString(),
);
          await DBHelper.addLog("Login success: $user");

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Lgoin has been Successfully"),
          ),
        );

        }

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      } else {
        if (!kIsWeb) {
          await DBHelper.addLog("Login failed: $email");
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Username or password is invalid"),
          ),
        );
      }
    } catch (e) {
      debugPrint("LOGIN ERROR: $e");

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Server error")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        // decoration: const BoxDecoration(
        //   // image: DecorationImage(
        //   //   // image: AssetImage('assets/images/bg.png'),
        //   //   fit: BoxFit.cover,
        //   // ),
        // ),
        child: Container(
          color: Colors.black.withOpacity(0.45),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  Image.asset(
                    'assets/images/jinn-tv-logo.png',
                    height: 80,
                  ),
                  const SizedBox(height: 48),

                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E1625).withOpacity(0.95),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Welcome Back',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 24),

                        _label("Email"),
                        _input(
                          hint: "Enter your email",
                          icon: Icons.email_outlined,
                          controller: emailCtrl,
                        ),

                        const SizedBox(height: 16),

                        _label("Password"),
                        _input(
                          hint: "Enter your password",
                          icon: Icons.lock_outline,
                          isPassword: true,
                          controller: passCtrl,
                        ),

                        const SizedBox(height: 8),

                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const ForgotPasswordScreen(),
                                ),
                              );
                            },
                            child: const Text(
                              'Forgot Password?',
                              style:
                                  TextStyle(color: Colors.purpleAccent),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.purpleAccent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _login,
                            child: const Text("Sign In"),
                          ),
                        ),

                        const SizedBox(height: 20),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "Don't have an account? ",
                              style: TextStyle(color: Colors.grey),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const SignupScreen(),
                                  ),
                                );
                              },
                              child: const Text(
                                "Sign Up",
                                style: TextStyle(
                                  color: Colors.purpleAccent,
                                ),
                              ),
                              
                            ),
                          ],
                        ),
                            Row(
                          children: const [
                            Expanded(child: Divider(color: Colors.grey)),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('OR', style: TextStyle(color: Colors.grey)),
                            ),
                            Expanded(child: Divider(color: Colors.grey)),
                          ],
                        ),

                        const SizedBox(height: 16),
                              /// GOOGLE
                        _socialButton(
                          text: 'Continue with Google', 
                          icon: 'assets/images/google.png',
                          bgColor: Colors.white,
                          textColor: Colors.black,
                        ),

                        const SizedBox(height: 12),

                        /// APPLE
                        _socialButton(
                          text: 'Continue with Apple',
                          icon: 'assets/images/apple.png',
                          bgColor: const Color(0xFF1C2536),
                          textColor: Colors.white,
                          border: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(color: Colors.grey),
        ),
      ),
    );
  }

  static Widget _input({
    required String hint,
    IconData? icon,
    bool isPassword = false,
    TextEditingController? controller,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.grey),
        prefixIcon:
            icon != null ? Icon(icon, color: Colors.grey) : null,
        filled: true,
        fillColor: const Color(0xFF1C2536),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

    /// SOCIAL BUTTON
  static Widget _socialButton({
    required String text,
    required String icon,
    required Color bgColor,
    required Color textColor,
    bool border = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: bgColor,
          side: border ? BorderSide(color: Colors.grey.shade700) : BorderSide.none,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: () {},
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(icon, height: 20),
            const SizedBox(width: 12),
            Text(text, style: TextStyle(color: textColor)),
          ],
        ),
      ),
    );
  }
}
