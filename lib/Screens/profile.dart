import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/theme_controller.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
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
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);

              await DBHelper.logout();
              try {
                await FirebaseAuth.instance.signOut();
              } catch (_) {}
              try {
                await GoogleSignIn.instance.signOut();
              } catch (_) {}

              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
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
                const Text(''),
              ],
            ),
          // actions: [
          //   IconButton(
          //     tooltip: 'Refresh',
          //     onPressed: _loadProfile,
          //     icon: const Icon(Icons.refresh),
          //   ),
          //   IconButton(
          //     tooltip: 'Logout',
          //     onPressed: _confirmLogout,
          //     icon: const Icon(Icons.logout),
          //   ),
          // ],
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
                // const SizedBox(height: 14),

                // _quickActionsRow(
                //   onHistory: () => _snack('History (todo)'),
                //   onSaved: () => _snack('Saved (todo)'),
                //   onSettings: () => _snack('Settings (todo)'),
                //   onHelp: () => _snack('Help (todo)'),
                // ),

                // const SizedBox(height: 16),

                // _sectionTitle('Library'),
                // const SizedBox(height: 10),
                // _sectionBox(children: [
                //   _tile(
                //     icon: Icons.history,
                //     title: 'History',
                //     subtitle: 'Videos you watched',
                //     onTap: () => _snack('History (todo)'),
                //   ),
                //   _divider(),
                //   _tile(
                //     icon: Icons.bookmark_outline,
                //     title: 'Watch later',
                //     subtitle: 'Saved videos',
                //     onTap: () => _snack('Watch later (todo)'),
                //   ),
                //   _divider(),
                //   _tile(
                //     icon: Icons.download_outlined,
                //     title: 'Downloads',
                //     subtitle: 'Offline (if enabled)',
                //     onTap: () => _snack('Downloads (todo)'),
                //   ),
                // ]),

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

//                 {
//   "id": 11,
//   "userid": "3561",
//   "user_login": null,
//   "user_pass": "96cae35ce8a9b0244178bf28e4966c2ce1b8385723a96a6b838858cdd6ca0a1e",
//   "user_nicename": "sarfaraza19990@gmail.com",
//   "user_email": "sarfaraza19990@gmail.com",
//   "user_url": null,
//   "user_registered": "2025-12-24 12:40:44",
//   "user_activation_key": null,
//   "user_status": "0",
//   "display_name": "sarfaraza19990@gmail.com",
//   "user_role": "Customer",
//   "status": "active"
// }

                const SizedBox(height: 16),

                _sectionTitle('Preferences'),
                const SizedBox(height: 10),
                _sectionBox(children: [
                  // SwitchListTile(
                  //   value: theme.themeMode == ThemeMode.dark,
                  //   title: const Text(
                  //     'Dark Theme',
                  //     style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                  //   ),
                  //   subtitle: const Text(
                  //     'Toggle dark/light mode',
                  //     style: TextStyle(color: Colors.white54),
                  //   ),
                  //   secondary: const Icon(Icons.dark_mode, color: Colors.white70),
                  //   activeColor: Colors.white,
                  //   onChanged: (value) {
                  //     value
                  //         ? context.read<ThemeController>().setDark()
                  //         : context.read<ThemeController>().setLight();
                  //   },
                  // ),
                  _divider(),
                  _tile(
                    icon: Icons.notifications_none,
                    title: 'Push Notifications',
                    subtitle: 'Manage notifications',
                           onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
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
                    label: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w900)),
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
          child: Row(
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
                    const SizedBox(height: 10),
                    // Row(
                    //   children: [
                    //     _chip('$watched videos'),
                    //     const SizedBox(width: 8),
                    //     _chip('${hours}h watch'),
                    //     const SizedBox(width: 8),
                    //     _chip('$saved saved'),
                    //   ],
                    // )
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.white.withOpacity(0.06),
        border: Border.all(color: Colors.white.withOpacity(0.10)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _quickActionsRow({
    required VoidCallback onHistory,
    required VoidCallback onSaved,
    required VoidCallback onSettings,
    required VoidCallback onHelp,
  }) {
    return Row(
      children: [
        Expanded(child: _quickBtn(Icons.history, 'History', onHistory)),
        const SizedBox(width: 10),
        Expanded(child: _quickBtn(Icons.bookmark_outline, 'Saved', onSaved)),
        const SizedBox(width: 10),
        Expanded(child: _quickBtn(Icons.settings, 'Settings', onSettings)),
        const SizedBox(width: 10),
        Expanded(child: _quickBtn(Icons.help_outline, 'Help', onHelp)),
      ],
    );
  }

  Widget _quickBtn(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.10)),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white70),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ],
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
      ),
    );
  }

  Widget _sectionBox({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.10)),
      ),
      child: Column(children: children),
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
