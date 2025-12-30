import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SupportUsScreen extends StatefulWidget {
  const SupportUsScreen({super.key});

  @override
  State<SupportUsScreen> createState() => _SupportUsScreenState();
}

class _SupportUsScreenState extends State<SupportUsScreen> {
  String? copiedField;

  Future<void> _copy(String value, String field) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    setState(() => copiedField = field);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied: $value')),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => copiedField = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    BoxDecoration cardDecor() => BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF0F172A), Color(0xFF020617)]
                : [
                    theme.colorScheme.primary.withOpacity(0.10),
                    theme.colorScheme.primary.withOpacity(0.04),
                  ],
          ),
        );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Image.asset('assets/images/jinn-tv-logo.png', height: 28),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HERO
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? const [Color(0xFF6B21A8), Color(0xFF7E22CE)]
                        : [theme.colorScheme.primary, theme.colorScheme.primaryContainer],
                  ),
                ),
                child: Column(
                  children: const [
                    Icon(Icons.favorite, size: 60, color: Colors.white),
                    SizedBox(height: 10),
                    Text(
                      'Support JinnTV',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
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

              const SizedBox(height: 18),

              Text('Why Support Us?', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(
                'Your generous donations help us create more high-quality Islamic content, maintain our platform, and reach more Muslims around the world with authentic Islamic knowledge.',
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
              ),

              const SizedBox(height: 14),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: const [
                  _MiniCard(icon: Icons.videocam, text: 'New Videos'),
                  _MiniCard(icon: Icons.public, text: 'Global Reach'),
                  _MiniCard(icon: Icons.menu_book, text: 'Free Education'),
                  _MiniCard(icon: Icons.lightbulb, text: 'Better Quality'),
                ],
              ),

              const SizedBox(height: 18),

              Text('Ways to Support', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),

              // BANK
              Container(
                decoration: cardDecor(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: theme.colorScheme.primary,
                          child: const Icon(Icons.account_balance, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Text('Bank Transfer',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 14),

                    _CopyRow(
                      label: 'Bank Name',
                      value: 'Meezan Bank Limited',
                      isCopied: copiedField == 'bank',
                      onCopy: () => _copy('Meezan Bank Limited', 'bank'),
                    ),
                    _CopyRow(
                      label: 'Account Title',
                      value: 'ISHARA FOUNDATION',
                      isCopied: copiedField == 'title',
                      onCopy: () => _copy('ISHARA FOUNDATION', 'title'),
                    ),
                    _CopyRow(
                      label: 'Account Number',
                      value: '0129-0103881491',
                      isCopied: copiedField == 'account',
                      onCopy: () => _copy('0129-0103881491', 'account'),
                    ),
                    _CopyRow(
                      label: 'IBAN No.',
                      value: 'PK48 MEZN 0001 2901 0388 1491',
                      isCopied: copiedField == 'iban',
                      onCopy: () => _copy('PK48 MEZN 0001 2901 0388 1491', 'iban'),
                    ),
                    _CopyRow(
                      label: 'Branch',
                      value: 'Muhammad Ali Society Branch',
                      isCopied: copiedField == 'branch',
                      onCopy: () => _copy('Muhammad Ali Society Branch', 'branch'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // OTHER WAYS
              Container(
                decoration: cardDecor(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('Other Ways to Help', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    SizedBox(height: 10),
                    _Bullet('Share our videos with family and friends'),
                    _Bullet('Subscribe to our YouTube channel'),
                    _Bullet('Leave positive reviews and feedback'),
                    _Bullet('Volunteer your skills and expertise'),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              Center(
                child: Column(
                  children: [
                    Text(
                      'May Allah reward you for your generosity and support',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text('JazakAllah Khair', style: TextStyle(color: theme.colorScheme.primary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MiniCard({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: isDark ? const Color(0xFF111827) : Colors.white,
        border: Border.all(color: isDark ? Colors.transparent : const Color(0xFFE5E7EB)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 30),
          const SizedBox(height: 10),
          Text(text, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _CopyRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isCopied;
  final VoidCallback onCopy;

  const _CopyRow({
    required this.label,
    required this.value,
    required this.isCopied,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1F2937) : const Color(0xFFF3F4F6);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey)),
          const SizedBox(height: 6),
          InkWell(
            onTap: onCopy,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: bg,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 10),
                  Icon(isCopied ? Icons.check : Icons.copy, color: theme.colorScheme.primary, size: 18),
                ],
              ),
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
          Text('• ', style: TextStyle(color: theme.colorScheme.primary, fontSize: 16)),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4))),
        ],
      ),
    );
  }
}
