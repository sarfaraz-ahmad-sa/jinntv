// lib/Screens/widgets/More_menu.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../privacy_policy.dart';
import '../profile.dart';
import '../Login.dart';
import '../ContactUs.dart';
import '../SupportUs.dart';
import '../AboutUs.dart';
import '../SearchScreen.dart';
import '../MyPlayListScreen.dart'; // ✅ ADD
import '../../db/db_helper.dart';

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

              // ✅ NEW: My Play List
              _divider(),
              _moreTile(
                context,
                icon: Icons.playlist_play_rounded,
                title: "My Play List",
                subtitle: "Saved videos",
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyPlayListScreen()),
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

          // ================= SOCIAL =================
          const SizedBox(height: 14),
          _sectionTitle("Social"),
          _sectionBox(
            context,
            children: [
              _social(
                Icons.facebook,
                'Facebook',
                'https://www.facebook.com/jinntvofficial',
              ),
              _divider(),
              _social(
                Icons.camera_alt_outlined,
                'Instagram',
                'https://www.instagram.com/jinntvofficial',
              ),
              _divider(),
              _social(
                Icons.play_circle,
                'YouTube',
                'https://youtube.com/@jinntvofficial',
              ),
              _divider(),
              _social(
                Icons.music_note,
                'TikTok',
                'https://www.tiktok.com/@jinntv1',
              ),
              _divider(),
              _social(
                Icons.business,
                'LinkedIn',
                'https://www.linkedin.com/company/jinn-tv/',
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
              "JinnTV v1.0.0 • © 2026",
              style: TextStyle(
                color: Colors.white38,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              ),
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
          fontSize: 13,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _sectionBox(BuildContext context, {required List<Widget> children}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.09)),
          ),
          child: Column(children: children),
        ),
      ),
    );
  }

  Widget _divider() =>
      Divider(height: 1, color: Colors.white.withOpacity(0.08));

  Widget _moreTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool destructive = false,
  }) {
    final titleColor = destructive ? Colors.redAccent : Colors.white;
    final subColor =
        destructive ? Colors.redAccent.withOpacity(0.75) : Colors.white54;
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

  // ================= SOCIAL TILE =================

  Widget _social(IconData icon, String title, String url) {
    return ListTile(
      onTap: () => _openUrl(url),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: Colors.white.withOpacity(0.06),
        child: Icon(icon, color: Colors.white70, size: 18),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
      subtitle: Text(
        url,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white54, fontSize: 12),
      ),
      trailing: const Icon(Icons.open_in_new, color: Colors.white38, size: 18),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  // ================= LOGOUT (BEST UI) =================

  Future<void> _confirmLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (_) => const _LogoutDialog(),
    );

    if (confirm != true) return;

    try {
      await DBHelper.logout();
    } catch (_) {}

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }
}

class _LogoutDialog extends StatelessWidget {
  const _LogoutDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            decoration: BoxDecoration(
              color: const Color(0xFF0B0F14).withOpacity(0.95),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.logout, color: Colors.redAccent, size: 34),
                const SizedBox(height: 12),
                const Text(
                  "Logout?",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "You’ll need to sign in again to access your account.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text(
                          "Cancel",
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text(
                          "Logout",
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
