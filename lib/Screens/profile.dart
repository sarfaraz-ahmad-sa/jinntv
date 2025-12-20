import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/theme_controller.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  final user = const {
    'name': 'Sarfaraz Ahmad',
    'email': 'sarfaraz@cartzlink.com',
    'phone': '+92 300 1234567',
    'joinDate': 'January 2024',
    'watched': 156,
    'saved': 23,
    'hours': 48,
  };

  void _logout(BuildContext context) {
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
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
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
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _profileHeader(context),
          const SizedBox(height: 24),
          _sectionTitle(context, 'Account Details'),
          _accountDetails(context),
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
      ),
    );
  }

  // ================= WIDGETS =================

  Widget _profileHeader(BuildContext context) {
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
                      user['name'] as String,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user['email'] as String,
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
              _stat('${user['watched']}', 'Videos'),
              _stat('${user['hours']}h', 'Watch Time'),
              _stat('${user['saved']}', 'Saved'),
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

  Widget _accountDetails(BuildContext context) {
    return _card(
      context,
      children: [
        _infoTile(Icons.person, 'Full Name', user['name'] as String),
        _divider(context),
        _infoTile(Icons.email, 'Email', user['email'] as String),
        _divider(context),
        _infoTile(Icons.phone, 'Phone', user['phone'] as String),
        _divider(context),
        _infoTile(Icons.calendar_today, 'Member Since', user['joinDate'] as String),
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
      onPressed: () => _logout(context),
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
    );
  }

  Widget _divider(BuildContext context) {
    return Divider(
      height: 1,
      color: Theme.of(context).dividerColor,
    );
  }
}
