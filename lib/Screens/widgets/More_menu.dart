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
    const bg = Color(0xFF0B0F14);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text("More", style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: "Search",
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      body: ListView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
        children: [
          _profileCard(context),
          const SizedBox(height: 14),

          _sectionTitle("General"),
          _sectionBox(
            context,
            children: [
              _moreTile(
                context,
                icon: Icons.person_outline,
                title: "Profile",
                subtitle: "View account & settings",
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                ),
              ),
              _divider(),
              _moreTile(
                context,
                icon: Icons.search,
                title: "Search",
                subtitle: "Find videos quickly",
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SearchScreen()),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          _sectionTitle("Support"),
          _sectionBox(
            context,
            children: [
              _moreTile(
                context,
                icon: Icons.favorite_border,
                title: "Support Us",
                subtitle: "Help us grow",
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SupportUsScreen()),
                ),
              ),
              _divider(),
              _moreTile(
                context,
                icon: Icons.call_outlined,
                title: "Contact Us",
                subtitle: "Get in touch",
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ContactUsScreen()),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          _sectionTitle("Admin / Debug"),
          _sectionBox(
            context,
            children: [
              _moreTile(
                context,
                icon: Icons.receipt_long_outlined,
                title: "SQL Logs",
                subtitle: "View API/DB logs",
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SqlLogsScreen()),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          _sectionTitle("Legal"),
          _sectionBox(
            context,
            children: [
              _moreTile(
                context,
                icon: Icons.info_outline,
                title: "About Us",
                subtitle: "Learn about JinnTV",
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AboutUsScreen()),
                ),
              ),
              _divider(),
              _moreTile(
                context,
                icon: Icons.privacy_tip_outlined,
                title: "Privacy Policy",
                subtitle: "Read our policy",
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          _sectionBox(
            context,
            children: [
              _moreTile(
                context,
                icon: Icons.logout,
                title: "Logout",
                subtitle: "Sign out from this device",
                destructive: true,
                onTap: () => _confirmLogout(context),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Center(
            child: Text(
              "JinnTV v1.0.0",
              style: TextStyle(color: Colors.white38),
            ),
          ),
        ],
      ),
    );
  }

  // ================= UI BUILDERS =================

  Widget _profileCard(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.10)),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white12,
                child: Icon(Icons.person, color: Colors.white70),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Profile",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "Manage your account & preferences",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withOpacity(0.10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                ),
                child: const Text("Open",
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white70,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _sectionBox(BuildContext context, {required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.10)),
      ),
      child: Column(children: children),
    );
  }

  Widget _divider() => Divider(height: 1, color: Colors.white.withOpacity(0.08));

  Widget _moreTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool destructive = false,
  }) {
    final titleColor = destructive ? Colors.redAccent : Colors.white;
    final subColor = destructive ? Colors.redAccent.withOpacity(0.75) : Colors.white54;
    final iconColor = destructive ? Colors.redAccent : Colors.white70;

    return ListTile(
      onTap: onTap,
      dense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: Colors.white.withOpacity(0.06),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: titleColor,
          fontWeight: FontWeight.w800,
        ),
      ),
      subtitle: Text(subtitle, style: TextStyle(color: subColor, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: Colors.white38),
    );
  }

  // ================= LOGOUT =================

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Logout"),
        content: const Text("Are you sure you want to logout?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            child: const Text(
              "Logout",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
