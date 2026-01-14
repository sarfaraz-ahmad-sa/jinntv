import 'dart:ui';
import 'package:flutter/material.dart';

import '../privacy_policy.dart';
import '../profile.dart';
import '../sql_logs_screen.dart';
import '../Login.dart';
import '../ContactUs.dart';
import '../SupportUs.dart';
import '../AboutUs.dart';
import '../SearchScreen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F14),
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text("More", style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.white12,
                  child: Icon(Icons.person, color: Colors.white70),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    "Profile",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  ),
                  child: const Text("Open"),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Divider(color: Colors.white.withOpacity(0.12)),
          moreTile(
            icon: Icons.favorite_border,
            title: "Support Us",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SupportUsScreen()),
            ),
          ),
          moreTile(
            icon: Icons.info_outline,
            title: "About Us",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutUsScreen()),
            ),
          ),
          moreTile(
            icon: Icons.privacy_tip_outlined,
            title: "Privacy Policy",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
            ),
          ),
          moreTile(
            icon: Icons.call_outlined,
            title: "Contact Us",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ContactUsScreen()),
            ),
          ),
          moreTile(
            icon: Icons.receipt_long_outlined,
            title: "SQL Logs",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SqlLogsScreen()),
            ),
          ),
          const SizedBox(height: 10),
          moreTile(
            icon: Icons.logout,
            title: "Logout",
            destructive: true,
            onTap: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
          ),
        ],
      ),
    );
  }
  Widget moreTile({
  required IconData icon,
  required String title,
  required VoidCallback onTap,
  bool destructive = false,
}) {
  final color = destructive ? Colors.redAccent : Colors.white;
  return ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: color),
    title: Text(title,
        style: TextStyle(color: color, fontWeight: FontWeight.w700)),
    trailing: const Icon(Icons.chevron_right, color: Colors.white54),
    onTap: onTap,
  );
}
}