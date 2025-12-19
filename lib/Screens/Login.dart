import 'package:flutter/material.dart';
import 'signup.dart';
import 'ForgotPassword.dart';
import 'home.dart';

class LoginScreen extends StatelessWidget {
  final bool showSuccessMessage;

  const LoginScreen({super.key, this.showSuccessMessage = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('../lib/assets/images/bg.png'),
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
          ),
        ),
        child: Container(
          color: Colors.black.withOpacity(0.45), // overlay
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 40),

                  /// LOGO
                  Image.asset(
                    '../lib/assets/images/jinn-tv-logo.png',
                    height: 80,
                  ),

                  const SizedBox(height: 48),

                  /// CARD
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
                          'Welcome Back',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(height: 24),

                        _label('Email'),
                        _input(
                          hint: 'Enter your email',
                          icon: Icons.email_outlined,
                        ),

                        const SizedBox(height: 16),

                        _label('Password'),
                        _input(
                          hint: 'Enter your password',
                          icon: Icons.lock_outline,
                          isPassword: true,
                        ),

                        const SizedBox(height: 8),

                        /// FORGOT PASSWORD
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
                              style: TextStyle(color: Colors.purpleAccent),
                            ),
                          ),
                        ),

                        /// SUCCESS MESSAGE
                        if (showSuccessMessage)
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.green),
                            ),
                            child: Row(
                              children: const [
                                Icon(Icons.check_circle,
                                    color: Colors.green),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Check your email for the confirmation link',
                                    style: TextStyle(
                                        color: Colors.green, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        /// SIGN IN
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
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const HomeScreen(),
                                ),
                              );
                            },
                            child: const Text('Sign In'),
                          ),
                        ),

                        const SizedBox(height: 24),

                        /// DIVIDER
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

                        /// GOOGLE
                        _socialButton(
                          text: 'Continue with Google',
                          icon: '../lib/assets/images/google.png',
                          bgColor: Colors.white,
                          textColor: Colors.black,
                        ),

                        const SizedBox(height: 12),

                        /// APPLE
                        _socialButton(
                          text: 'Continue with Apple',
                          icon: '../lib/assets/images/apple.png',
                          bgColor: const Color(0xFF1C2536),
                          textColor: Colors.white,
                          border: true,
                        ),

                        const SizedBox(height: 20),

                        /// SIGN UP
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
                                'Sign Up',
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

  /// LABEL
  static Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(color: Colors.grey)),
      ),
    );
  }

  /// INPUT
  static Widget _input({
    required String hint,
    IconData? icon,
    bool isPassword = false,
  }) {
    return TextField(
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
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
