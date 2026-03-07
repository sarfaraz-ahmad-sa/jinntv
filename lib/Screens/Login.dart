// lib/Screens/login.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'app_shell.dart';
import 'home.dart';
import 'signup.dart';
import 'ForgotPassword.dart';
import '../db/db_helper.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();

  static const String loginUrl = "https://jinntv.com/login_app.php";
  static const String signupUrl = "https://jinntv.com/php_scripts/data.php";

  @override
  void dispose() {
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  // ✅ SAVE FCM TOKEN AFTER SESSION IS SAVED
  Future<void> _saveTokenAfterSession() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;

    final userId = await DBHelper.getUserIdInt(); // session.userid -> int
    if (userId == null || userId <= 0) return;

    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.isEmpty) return;

    final res = await http.post(
      Uri.parse("https://jinntv.com/api_forApp/saveFirebaseToken.php"),
      body: {
        "user_id": userId.toString(),
        "fcm_token": token,
        "device": "android",
      },
    );

    debugPrint("Login token save => ${res.statusCode} ${res.body}");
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

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['status'] == 'success') {
        final user = data['user'];

        if (!kIsWeb) {
            await DBHelper.addUsers(
        userid: (user['id'] ?? '').toString(),
        username: (user['name'] ?? '').toString(),
        password: password,
        email: (user['email'] ?? '').toString(),
        phoneno: (user['phoneno'] ?? '').toString(),
        user_registered: (user['user_registered'] ?? '').toString(),
        displayName: (user['display_name'] ?? user['name'] ?? '').toString(),
        userRole: (user['user_role'] ?? '').toString(),
        status: (user['status'] ?? '').toString(),
      );

          await DBHelper.saveSession(
            userid: user['id'].toString(),
            email: user['email'].toString(),
          );

          // ✅ token save right after session
          await _saveTokenAfterSession();

          await DBHelper.addLog("Login success: $user");
        }

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AppShell()),
        );
      } else {
        if (!kIsWeb) {
          await DBHelper.addLog("Login failed: $email");
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Username or password is invalid")),
        );
      }
    } catch (e) {
      debugPrint("LOGIN ERROR: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Server error")),
      );
    }
  }

  // ----------------------------
  // ✅ GOOGLE: API LOGIN + AUTO SIGNUP
  // ----------------------------

  Future<Map<String, dynamic>?> _apiLoginGoogle({
    required String email,
    required String googleUid,
  }) async {
    try {
      final res = await http.post(
        Uri.parse(loginUrl),
        body: {
          'email': email,
          'password': '', // google case
          'isGoogle': '1',
          'google_uid': googleUid,
          'isApp': '1',
        },
      );

      debugPrint("API LOGIN(G) STATUS: ${res.statusCode}");
      debugPrint("API LOGIN(G) BODY: ${res.body}");

      if (res.statusCode != 200) return null;

      final data = jsonDecode(res.body);
      if (data is Map<String, dynamic> && data['status'] == 'success') {
        return data;
      }
      return null;
    } catch (e) {
      debugPrint("API LOGIN(G) ERROR: $e");
      return null;
    }
  }

  Future<bool> _apiSignupGoogle({
    required String name,
    required String email,
    required String googleUid,
  }) async {
    try {
      final res = await http.post(
        Uri.parse(signupUrl),
        body: {
          'fullname': name.isNotEmpty ? name : 'Google User',
          'uemail': email,
          'phoneno': '', // optional
          'upassword': googleUid, // placeholder
          'isApp': '1',
          'isGoogle': '1',
          'google_uid': googleUid,
        },
      );

      debugPrint("API SIGNUP(G) STATUS: ${res.statusCode}");
      debugPrint("API SIGNUP(G) BODY: ${res.body}");

      if (res.statusCode != 200) return false;

      final body = res.body.trim();
      // Your API: "1" success, "2" already exists
      return (body == "1" || body == "2");
    } catch (e) {
      debugPrint("API SIGNUP(G) ERROR: $e");
      return false;
    }
  }

  Future<void> _loginWithGoogle() async {
    try {
      await GoogleSignIn.instance.initialize();

      final googleUser = await GoogleSignIn.instance.authenticate();
      if (googleUser == null) return;

      final googleAuth = googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final userCred =
          await FirebaseAuth.instance.signInWithCredential(credential);

      final firebaseUser = userCred.user;
      if (firebaseUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Google login failed")),
        );
        return;
      }

      final email = (firebaseUser.email ?? '').trim();
      final name = (firebaseUser.displayName ?? '').trim();
      final uid = firebaseUser.uid;

      if (email.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Google email not available")),
        );
        return;
      }

      Map<String, dynamic>? apiData =
          await _apiLoginGoogle(email: email, googleUid: uid);
      if (apiData == null) {
        final created =
            await _apiSignupGoogle(name: name, email: email, googleUid: uid);

        if (!created) {
          if (!kIsWeb) {
            await DBHelper.addLog("Google API signup failed: $email");
          }
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Server signup failed")),
          );
          return;
        }

        apiData = await _apiLoginGoogle(email: email, googleUid: uid);
      }

      if (apiData == null || apiData['user'] == null) {
        if (!kIsWeb) {
          await DBHelper.addLog("Google API login failed: $email");
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Server login failed")),
        );
        return;
      }

      final user = apiData['user'];

      if (!kIsWeb) {
        await DBHelper.addUsers(
          userid: user['id'].toString(),
          username: user['name'].toString(),
          password: '', // google case
          email: user['email'].toString(),
          user_registered: user['user_registered'].toString(),
          displayName: user['display_name'].toString(),
          userRole: user['user_role'].toString(),
          status: user['status'].toString(),
        );

        await DBHelper.saveSession(
          userid: user['id'].toString(),
          email: user['email'].toString(),
        );

        // ✅ token save right after session
        await _saveTokenAfterSession();

        await DBHelper.addLog("Google login success(API): $user");
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AppShell()),
      );
    } on FirebaseAuthException catch (e) {
      debugPrint("FIREBASE AUTH ERROR: ${e.code} - ${e.message}");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? "Google login error")),
      );
    } catch (e) {
      debugPrint("GOOGLE LOGIN ERROR: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Google login error")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        child: Container(
          color: Colors.black.withOpacity(0.45),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  Image.asset('assets/images/jinn-tv-logo.png', height: 80),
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
                                  builder: (_) => const ForgotPasswordScreen(),
                                ),
                              );
                            },
                            child: const Text(
                              'Forgot Password?',
                              style: TextStyle(color: Colors.purpleAccent),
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
                                    builder: (_) => const SignupScreen(),
                                  ),
                                );
                              },
                              child: const Text(
                                "Sign Up",
                                style: TextStyle(color: Colors.purpleAccent),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: const [
                            Expanded(child: Divider(color: Colors.grey)),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('OR',
                                  style: TextStyle(color: Colors.grey)),
                            ),
                            Expanded(child: Divider(color: Colors.grey)),
                          ],
                        ),
                        const SizedBox(height: 16),

                        /// ✅ GOOGLE
                        _socialButton(
                          text: 'Continue with Google',
                          icon: 'assets/images/google.png',
                          bgColor: Colors.white,
                          textColor: Colors.black,
                          onPressed: _loginWithGoogle,
                        ),

                        const SizedBox(height: 12),

                        /// APPLE (placeholder)
                        // _socialButton(
                        //   text: 'Continue with Apple',
                        //   icon: 'assets/images/apple.png',
                        //   bgColor: const Color(0xFF1C2536),
                        //   textColor: Colors.white,
                        //   border: true,
                        //   onPressed: () {
                        //     ScaffoldMessenger.of(context).showSnackBar(
                        //       const SnackBar(
                        //           content: Text("Apple login not implemented")),
                        //     );
                        //   },
                        // ),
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
        child: Text(text, style: const TextStyle(color: Colors.grey)),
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
        prefixIcon: icon != null ? Icon(icon, color: Colors.grey) : null,
        filled: true,
        fillColor: const Color(0xFF1C2536),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  static Widget _socialButton({
    required String text,
    required String icon,
    required Color bgColor,
    required Color textColor,
    bool border = false,
    VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: bgColor,
          side: border
              ? BorderSide(color: Colors.grey.shade700)
              : BorderSide.none,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: onPressed,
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
