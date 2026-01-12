import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/theme_controller.dart';

// ✅ Optional: if you want sign-out for firebase/google
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../db/db_helper.dart';
import 'login.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loading = true;
  String? _error;

  Map<String, dynamic>? _user; // dynamic user data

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
      // 1) session
      final session = await DBHelper.getSession(); // {userid,email}
      if (session == null || (session['userid'] ?? '').toString().isEmpty) {
        setState(() {
          _loading = false;
          _error = "No active session found";
        });
        return;
      }

      // 2) user from local db (if available)
      // You can implement DBHelper.getUserById OR fallback from session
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
        // stats placeholders (you can load from API later)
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

              // ✅ Clear local session/db
              await DBHelper.logout();

              // ✅ Also sign out firebase/google (safe try-catch)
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
      appBar: AppBar(
        title: const Text('Profile'),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadProfile,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_error != null)
              ? _errorView(context)
              : _profileView(context, theme),
    );
  }

  Widget _errorView(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error ?? 'Something went wrong',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _loadProfile,
              child: const Text("Retry"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileView(BuildContext context, ThemeController theme) {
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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _profileHeader(
          context,
          name: name,
          email: email,
          watched: watched,
          saved: saved,
          hours: hours,
        ),
        const SizedBox(height: 24),
        _sectionTitle(context, 'Account Details'),
        _accountDetails(
          context,
          name: name,
          email: email,
          phone: phone,
          joinDate: joinDate,
        ),
        const SizedBox(height: 24),
        _sectionTitle(context, 'Preferences'),
        _preferences(context, theme),
        const SizedBox(height: 24),
        _logoutButton(context),
        const SizedBox(height: 16),
        const Center(
          child: Text(
            'JinnTV v1.0.0',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      ],
    );
  }

  // ================= WIDGETS =================

  Widget _profileHeader(
    BuildContext context, {
    required String name,
    required String email,
    required String watched,
    required String saved,
    required String hours,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6D28D9), Color(0xFF9333EA)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                children: [
                  const CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.person, size: 40, color: Colors.white),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: Colors.purpleAccent,
                      child: const Icon(Icons.edit, size: 14, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: Colors.white24),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _stat('$watched', 'Videos'),
              _stat('${hours}h', 'Watch Time'),
              _stat('$saved', 'Saved'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium,
    );
  }

  Widget _accountDetails(
    BuildContext context, {
    required String name,
    required String email,
    required String phone,
    required String joinDate,
  }) {
    return _card(
      context,
      children: [
        _infoTile(Icons.person, 'Full Name', name),
        _divider(context),
        _infoTile(Icons.email, 'Email', email),
        _divider(context),
        _infoTile(Icons.phone, 'Phone', phone.isEmpty ? '-' : phone),
        _divider(context),
        _infoTile(Icons.calendar_today, 'Member Since', joinDate.isEmpty ? '-' : joinDate),
      ],
    );
  }

  Widget _preferences(BuildContext context, ThemeController theme) {
    return _card(
      context,
      children: [
        ListTile(
          leading: const Icon(Icons.notifications, color: Colors.purpleAccent),
          title: const Text('Push Notifications'),
          subtitle: const Text('Manage notifications'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {},
        ),
        _divider(context),
        SwitchListTile(
          value: theme.themeMode == ThemeMode.dark,
          title: const Text('Dark Theme'),
          subtitle: const Text('Toggle dark/light mode'),
          onChanged: (value) {
            value
                ? context.read<ThemeController>().setDark()
                : context.read<ThemeController>().setLight();
          },
        ),
      ],
    );
  }

  Widget _logoutButton(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red.withOpacity(0.1),
        foregroundColor: Colors.red,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      icon: const Icon(Icons.logout),
      label: const Text('Logout'),
      onPressed: _confirmLogout,
    );
  }

  Widget _card(BuildContext context, {required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: children),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.purpleAccent,
        child: Icon(icon, color: Colors.white, size: 18),
      ),
      title: Text(label, style: const TextStyle(fontSize: 12)),
      subtitle: Text(value),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {},
    );
  }

  Widget _divider(BuildContext context) {
    return Divider(
      height: 1,
      color: Theme.of(context).dividerColor,
    );
  }
}
