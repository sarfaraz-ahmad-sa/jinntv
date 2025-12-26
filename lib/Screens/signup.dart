import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:intl_phone_field/intl_phone_field.dart';

import '../db/db_helper.dart';
import 'login.dart';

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

  static const String signupUrl =
      "https://jinntv.com/php_scripts/data.php";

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

    if (name.isEmpty ||
        email.isEmpty ||
        fullPhoneNumber.isEmpty ||
        password.isEmpty) {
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

      if (response.statusCode == 200 &&
          response.body.trim() == "1") {

      if (!kIsWeb) {
  // await DBHelper.saveSession(email);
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
          MaterialPageRoute(builder: (_) => LoginScreen()),
        );
      } 
       else if(response.body.trim() == "2") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error! This user already exists")),
        );
      }
      else {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        // decoration: const BoxDecoration( for   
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

                  const SizedBox(height: 32),

                  Container(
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
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Already a member? ',
                              style: TextStyle(color: Colors.grey),
                            ),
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
}
