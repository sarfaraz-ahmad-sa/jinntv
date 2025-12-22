import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SupportUsScreen extends StatefulWidget {
  const SupportUsScreen({super.key});

  @override
  State<SupportUsScreen> createState() => _SupportUsScreenState();
}

class _SupportUsScreenState extends State<SupportUsScreen> {
  String? copiedField;

  void copyText(String value, String field) async {
    await Clipboard.setData(ClipboardData(text: value));
    setState(() => copiedField = field);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => copiedField = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    BoxDecoration themedCard() => BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? const [Color(0xFF0F172A), Color(0xFF020617)]
                : [
                    theme.colorScheme.primary.withOpacity(0.12),
                    theme.colorScheme.primary.withOpacity(0.05),
                  ],
          ),
          borderRadius: BorderRadius.circular(16),
        );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      /// APP BAR
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Image.asset('assets/images/jinn-tv-logo.png', height: 42),
      ),

      /// BODY
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// HERO
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF6B21A8), Color(0xFF7E22CE)]
                      : [
                          theme.colorScheme.primary,
                          theme.colorScheme.primaryContainer,
                        ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: const [
                  Icon(Icons.favorite_border,
                      size: 60, color: Colors.white),
                  SizedBox(height: 12),
                  Text(
                    'Support JinnTV',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Help us continue providing quality Islamic content to the global Muslim community',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, height: 1.4),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            /// WHY SUPPORT
            Text(
              'Why Support Us?',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Your generous donations help us create more high-quality Islamic content, '
              'maintain our platform, and reach more Muslims worldwide.',
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
            ),

            const SizedBox(height: 16),

            /// FEATURES GRID
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: const [
                _FeatureCard(icon: Icons.videocam, text: 'New Videos'),
                _FeatureCard(icon: Icons.public, text: 'Global Reach'),
                _FeatureCard(icon: Icons.menu_book, text: 'Free Education'),
                _FeatureCard(icon: Icons.lightbulb, text: 'Better Quality'),
              ],
            ),

            const SizedBox(height: 24),

            /// WAYS TO SUPPORT
            Text(
              'Ways to Support',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            /// BANK CARD
            Container(
              padding: const EdgeInsets.all(16),
              decoration: themedCard(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: theme.colorScheme.primary,
                        child: const Icon(Icons.account_balance,
                            color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Bank Transfer',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _CopyField(
                    label: 'Bank Name',
                    value: 'Meezan Bank Limited',
                    copied: copiedField == 'bank',
                    onCopy: () =>
                        copyText('Meezan Bank Limited', 'bank'),
                  ),
                  _CopyField(
                    label: 'Account Title',
                    value: 'ISHARA FOUNDATION',
                    copied: copiedField == 'title',
                    onCopy: () =>
                        copyText('ISHARA FOUNDATION', 'title'),
                  ),
                  _CopyField(
                    label: 'Account Number',
                    value: '0129-0103881491',
                    copied: copiedField == 'account',
                    onCopy: () =>
                        copyText('0129-0103881491', 'account'),
                  ),
                  _CopyField(
                    label: 'IBAN No.',
                    value: 'PK48 MEZN 0001 2901 0388 1491',
                    copied: copiedField == 'iban',
                    onCopy: () => copyText(
                        'PK48 MEZN 0001 2901 0388 1491', 'iban'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            /// OTHER WAYS
            Container(
              padding: const EdgeInsets.all(16),
              decoration: themedCard(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Other Ways to Help',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 12),
                  _Bullet('Share our videos with family and friends'),
                  _Bullet('Subscribe to our YouTube channel'),
                  _Bullet('Leave positive reviews and feedback'),
                  _Bullet('Volunteer your skills and expertise'),
                ],
              ),
            ),

            const SizedBox(height: 24),

            /// FOOTER
            Center(
              child: Column(
                children: [
                  Text(
                    'May Allah reward you for your generosity and support',
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'JazakAllah Khair',
                    style: TextStyle(color: theme.colorScheme.primary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------- REUSABLE WIDGETS ----------

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String text;

  const _FeatureCard({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 32),
          const SizedBox(height: 8),
          Text(text, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _CopyField extends StatelessWidget {
  final String label;
  final String value;
  final bool copied;
  final VoidCallback onCopy;

  const _CopyField({
    required this.label,
    required this.value,
    required this.copied,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(child: Text(value)),
                Icon(
                  copied ? Icons.check : Icons.copy,
                  color: theme.colorScheme.primary,
                  size: 18,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final String text;
  const _Bullet(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ',
              style: TextStyle(
                  color: theme.colorScheme.primary, fontSize: 16)),
          Expanded(
            child: Text(text,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(height: 1.4)),
          ),
        ],
      ),
    );
  }
}
