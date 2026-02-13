// lib/Screens/profile.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/theme_controller.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'sql_logs_screen.dart';
import 'notifications_screen.dart';

import '../db/db_helper.dart';
import 'login.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color _bg = Color(0xFF0B0F14);

  bool _loading = true;
  String? _error;

  Map<String, dynamic>? _user;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final session = await DBHelper.getSession();
      if (session == null || (session['userid'] ?? '').toString().isEmpty) {
        setState(() {
          _loading = false;
          _error = "No active session found";
        });
        return;
      }

      Map<String, dynamic>? user =
          await DBHelper.fetchUser(session['userid'].toString());

      user ??= {
        'id': session['userid'].toString(),
        'name': 'User',
        'email': session['email'].toString(),
        'phone': '',
        'user_registered': '',
        'display_name': '',
        'user_role': '',
        'status': '',
        'watched': 0,
        'saved': 0,
        'hours': 0,
      };

      setState(() {
        _user = user;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _confirmLogout() async {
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

    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();

    return Scaffold(
      backgroundColor: _bg,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_error != null)
              ? _errorView()
              : _profileView(theme),
    );
  }

  Widget _errorView() {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text('You', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error ?? 'Something went wrong',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.redAccent),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadProfile,
                child: const Text("Retry"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _profileView(ThemeController theme) {
    final u = _user!;

    final name = (u['display_name']?.toString().trim().isNotEmpty == true)
        ? u['display_name'].toString()
        : (u['name'] ?? 'User').toString();

    final email = (u['email'] ?? '').toString();
    final phone = (u['phone'] ?? '').toString();
    final joinDate = (u['user_registered'] ?? '').toString();
    final watched = (u['watched'] ?? 0).toString();
    final saved = (u['saved'] ?? 0).toString();
    final hours = (u['hours'] ?? 0).toString();

    return CustomScrollView(
      physics: const ClampingScrollPhysics(),
      slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: _bg,
          elevation: 0,
          foregroundColor: Colors.white,
          title: Row(
            children: [
              Image.asset('assets/images/jinn-tv-logo.png', height: 40),
              const SizedBox(width: 10),
              const Text(
                'Profile',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _profileCard(
                  name: name,
                  email: email,
                  watched: watched,
                  saved: saved,
                  hours: hours,
                ),

                const SizedBox(height: 16),

                _sectionTitle('Account'),
                const SizedBox(height: 10),
                _sectionBox(children: [
                  _tile(
                    icon: Icons.person_outline,
                    title: 'Full name',
                    subtitle: name,
                    onTap: () => _snack('Edit name (todo)'),
                  ),
                  _divider(),
                  _tile(
                    icon: Icons.email_outlined,
                    title: 'Email',
                    subtitle: email.isEmpty ? '-' : email,
                    onTap: () {},
                  ),
                  _divider(),
                  _tile(
                    icon: Icons.phone_outlined,
                    title: 'Phone',
                    subtitle: phone.isEmpty ? '-' : phone,
                    onTap: () => _snack('Edit phone (todo)'),
                  ),
                  _divider(),
                  _tile(
                    icon: Icons.calendar_month_outlined,
                    title: 'Member since',
                    subtitle: joinDate.isEmpty ? '-' : joinDate,
                    onTap: () {},
                  ),
                ]),

                const SizedBox(height: 16),

                _sectionTitle('Preferences'),
                const SizedBox(height: 10),
                _sectionBox(children: [
                  _tile(
                    icon: Icons.notifications_none,
                    title: 'Push Notifications',
                    subtitle: 'Manage notifications',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    ),
                  ),
                ]),

                const SizedBox(height: 16),

                _sectionTitle('Admin / Debug'),
                const SizedBox(height: 10),
                _sectionBox(children: [
                  _tile(
                    icon: Icons.cleaning_services_outlined,
                    title: 'Clear cache',
                    subtitle: 'Remove temporary stored data',
                    onTap: () => _snack('Clear cache (todo)'),
                  ),
                  _divider(),
                  _tile(
                    icon: Icons.bug_report_outlined,
                    title: 'Debug logs',
                    subtitle: 'Open logs screen (if you have)',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SqlLogsScreen()),
                    ),
                  ),
                ]),

                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: Colors.redAccent.withOpacity(0.12),
                      foregroundColor: Colors.redAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _confirmLogout,
                    icon: const Icon(Icons.logout),
                    label: const Text(
                      'Logout',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                const Center(
                  child: Text('JinnTV v1.0.0', style: TextStyle(color: Colors.white38)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ================= UI PIECES =================

  Widget _profileCard({
    required String name,
    required String email,
    required String watched,
    required String saved,
    required String hours,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.10)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Stack(
                    children: [
                      const CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.white12,
                        child: Icon(Icons.person, color: Colors.white70),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          height: 18,
                          width: 18,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white12),
                          ),
                          child: const Icon(Icons.edit, size: 12, color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email.isEmpty ? '—' : email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      const SizedBox(height: 4),
                      const Text(
                        "Manage your account & preferences",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white70,
        fontWeight: FontWeight.w900,
        fontSize: 13,
        letterSpacing: 0.6,
      ),
    );
  }

  Widget _sectionBox({required List<Widget> children}) {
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

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: Colors.white.withOpacity(0.06),
        child: Icon(icon, color: Colors.white70, size: 18),
      ),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white54, fontSize: 12),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.white38),
    );
  }

  Widget _divider() => Divider(height: 1, color: Colors.white.withOpacity(0.08));

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _LogoutDialog extends StatelessWidget {
  const _LogoutDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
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
