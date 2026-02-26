import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'dart:convert';
import 'app_shell.dart';

// ✅ Firebase + Google
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../db/db_helper.dart';
import 'login.dart';
import 'home.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController nameCtrl = TextEditingController();
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();

  String fullPhoneNumber = '';

  static const String signupUrl = "https://jinntv.com/php_scripts/data.php";
  static const String loginUrl  = "https://jinntv.com/login_app.php";

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    final name = nameCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final password = passCtrl.text.trim();

    if (name.isEmpty || email.isEmpty || fullPhoneNumber.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("All fields are required")),
      );
      return;
    }

    try {
      final response = await http.post(
        Uri.parse(signupUrl),
        body: {
          'fullname': name,
          'uemail': email,
          'phoneno': fullPhoneNumber,
          'upassword': password,
          'isApp': '1',
        },
      );

      if (response.statusCode == 200 && response.body.trim() == "1") {
        if (!kIsWeb) {
          await DBHelper.addLog("Signup success: $email");
          await DBHelper.addusers_signup(
            name: name,
            email: email,
            password: password,
            phone: fullPhoneNumber,
          );
        }

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Success! Your account has been registered successfully")),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      } else if (response.body.trim() == "2") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error! This user already exists")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Signup failed")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("no connection!")),
      );
    }
  }

  // ----------------------------
  // ✅ GOOGLE SIGNUP/LOGIN via API
  // ----------------------------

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
          'phoneno': '',
          'upassword': googleUid,
          'isApp': '1',
          'isGoogle': '1',
          'google_uid': googleUid,
        },
      );

      debugPrint("API SIGNUP(G) STATUS: ${res.statusCode}");
      debugPrint("API SIGNUP(G) BODY: ${res.body}");

      if (res.statusCode != 200) return false;

      final body = res.body.trim();
      return (body == "1" || body == "2");
    } catch (e) {
      debugPrint("API SIGNUP(G) ERROR: $e");
      return false;
    }
  }

  Future<Map<String, dynamic>?> _apiLoginGoogle({
    required String email,
    required String googleUid,
  }) async {
    try {
      final res = await http.post(
        Uri.parse(loginUrl),
        body: {
          'email': email,
          'password': '',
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

  Future<void> _continueWithGoogle() async {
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
      if (firebaseUser == null) return;

      final email = (firebaseUser.email ?? '').trim();
      final name  = (firebaseUser.displayName ?? '').trim();
      final uid   = firebaseUser.uid;

      if (email.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Google email not available")),
        );
        return;
      }

      // 1) Ensure user exists on server (1=created, 2=already exists)
      final ok = await _apiSignupGoogle(name: name, email: email, googleUid: uid);
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Server signup failed")),
        );
        return;
      }

      // 2) Login on server to fetch user record
      final apiData = await _apiLoginGoogle(email: email, googleUid: uid);
      if (apiData == null || apiData['user'] == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Server login failed")),
        );
        return;
      }

      final user = apiData['user'];

      if (!kIsWeb) {
        await DBHelper.saveSession(
          userid: user['id'].toString(),
          email: user['email'].toString(),
        );
        await DBHelper.addLog("Google signup/login success(API): $user");
      }

      // if (!mounted) return;
      // Navigator.pushReplacement(
      //   context,
      //   MaterialPageRoute(builder: (_) => const HomeScreen()),
      // );

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AppShell()),
      );
    } catch (e) {
      debugPrint("GOOGLE SIGNUP ERROR: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Google signup error")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;

            return Container(
              color: Colors.black.withOpacity(0.45),
              width: width,
              height: height,
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 20,
                  ),
                  child: Column(
                    children: [
                      SizedBox(height: height * 0.05),
                      Image.asset('assets/images/jinn-tv-logo.png', height: height * 0.1),
                      SizedBox(height: height * 0.05),
                      Container(
                        width: width > 500 ? 420 : double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E1625).withOpacity(0.95),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.grey.shade800),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Create Account',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 24),

                            _label('Full Name'),
                            _input(
                              controller: nameCtrl,
                              hint: 'Enter your full name',
                              icon: Icons.person_outline,
                            ),
                            const SizedBox(height: 16),

                            _label('Email'),
                            _input(
                              controller: emailCtrl,
                              hint: 'Enter your email',
                              icon: Icons.email_outlined,
                              keyboard: TextInputType.emailAddress,
                            ),
                            const SizedBox(height: 16),

                            _label('WhatsApp No'),
                            IntlPhoneField(
                              initialCountryCode: 'PK',
                              dropdownIconPosition: IconPosition.trailing,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                hintText: 'Enter WhatsApp number',
                                hintStyle: const TextStyle(color: Colors.grey),
                                filled: true,
                                fillColor: const Color(0xFF1C2536),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onChanged: (phone) {
                                fullPhoneNumber = phone.completeNumber;
                              },
                            ),
                            const SizedBox(height: 16),

                            _label('Password'),
                            _input(
                              controller: passCtrl,
                              hint: 'Create a password',
                              icon: Icons.lock_outline,
                              isPassword: true,
                            ),
                            const SizedBox(height: 24),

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
                                onPressed: _createAccount,
                                child: const Text('Create Account'),
                              ),
                            ),

                            const SizedBox(height: 20),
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
                            const SizedBox(height: 20),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text('Already a member? ', style: TextStyle(color: Colors.grey)),
                                GestureDetector(
                                  onTap: () => Navigator.pop(context),
                                  child: const Text(
                                    'Login',
                                    style: TextStyle(
                                      color: Colors.purpleAccent,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            _socialButton(
                              text: 'Continue with Google',
                              icon: 'assets/images/google.png',
                              bgColor: Colors.white,
                              textColor: Colors.black,
                              onPressed: _continueWithGoogle,
                            ),

                            const SizedBox(height: 12),

                            _socialButton(
                              text: 'Continue with Apple',
                              icon: 'assets/images/apple.png',
                              bgColor: const Color(0xFF1C2536),
                              textColor: Colors.white,
                              border: true,
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(color: Colors.grey)),
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String hint,
    IconData? icon,
    bool isPassword = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      keyboardType: keyboard,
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
          side: border ? BorderSide(color: Colors.grey.shade700) : BorderSide.none,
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
