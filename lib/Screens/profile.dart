import 'package:flutter/material.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool isDarkTheme = true;

  final user = {
    'name': 'Sarfaraz Ahmad',
    'email': 'sarfaraz@cartzlink.com',
    'phone': '+92 300 1234567',
    'joinDate': 'January 2024',
    'watched': 156,
    'saved': 23,
    'hours': 48,
  };

  void _logout() {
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
              Navigator.pop(context); // back to login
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
    return Scaffold(
      backgroundColor: isDarkTheme ? Colors.black : Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Profile'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _profileHeader(),
          const SizedBox(height: 24),
          _sectionTitle('Account Details'),
          _accountDetails(),
          const SizedBox(height: 24),
          _sectionTitle('Preferences'),
          _preferences(),
          const SizedBox(height: 24),
          _logoutButton(),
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

  Widget _profileHeader() {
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
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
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

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: isDarkTheme ? Colors.white : Colors.black,
      ),
    );
  }

  Widget _accountDetails() {
    return _card(
      children: [
        _infoTile(Icons.person, 'Full Name', user['name'] as String),
        _divider(),
        _infoTile(Icons.email, 'Email', user['email'] as String),
        _divider(),
        _infoTile(Icons.phone, 'Phone', user['phone'] as String),
        _divider(),
        _infoTile(Icons.calendar_today, 'Member Since', user['joinDate'] as String),
      ],
    );
  }

  Widget _preferences() {
    return _card(
      children: [
        ListTile(
          leading: const Icon(Icons.notifications, color: Colors.purpleAccent),
          title: const Text('Push Notifications'),
          subtitle: const Text('Manage notifications'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {},
        ),
        _divider(),
        SwitchListTile(
          value: isDarkTheme,
          onChanged: (val) => setState(() => isDarkTheme = val),
          title: const Text('Dark Theme'),
          subtitle: const Text('Toggle dark/light mode'),
        ),
      ],
    );
  }

  Widget _logoutButton() {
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
      onPressed: _logout,
    );
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkTheme ? const Color(0xFF0E1625) : Colors.white,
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

  Widget _divider() {
    return Divider(
      height: 1,
      color: isDarkTheme ? Colors.white12 : Colors.grey[300],
    );
  }
}
