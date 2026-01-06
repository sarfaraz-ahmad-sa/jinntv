import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SupportUsScreen extends StatefulWidget {
  const SupportUsScreen({super.key});

  @override
  State<SupportUsScreen> createState() => _SupportUsScreenState();
}

class _SupportUsScreenState extends State<SupportUsScreen> {
  String? copiedField;

  static const _logoAsset = 'assets/images/jinn-tv-logo.png';

  // Bank details (single source of truth)
  static const _bankName = 'Meezan Bank Limited';
  static const _accountTitle = 'ISHARA FOUNDATION';
  static const _accountNumber = '0129-0103881491';
  static const _iban = 'PK48 MEZN 0001 2901 0388 1491';
  static const _branch = 'Muhammad Ali Society Branch';

  Future<void> _copy(String value, String field) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;

    setState(() => copiedField = field);

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Copied: $value'),
        duration: const Duration(seconds: 2),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && copiedField == field) {
        setState(() => copiedField = null);
      }
    });
  }

  Future<void> _copyAllBankDetails() async {
    final all = [
      'Bank Name: $_bankName',
      'Account Title: $_accountTitle',
      'Account Number: $_accountNumber',
      'IBAN: $_iban',
      'Branch: $_branch',
    ].join('\n');

    HapticFeedback.lightImpact();
    await _copy(all, 'all');
  }

  void _openValueFullScreen(String label, String value) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _FullScreenValueView(label: label, value: value),
      ),
    );
  }

  void _openBankBottomSheet() {
    HapticFeedback.lightImpact();

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final cs = theme.colorScheme;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: cs.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.account_balance_rounded, color: cs.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Bank Details',
                        style: (theme.textTheme.titleMedium ?? const TextStyle(fontSize: 18))
                            .copyWith(fontWeight: FontWeight.w900),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _copyAllBankDetails,
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copy All'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                _CopyRowModern(
                  label: 'Bank Name',
                  value: _bankName,
                  isCopied: copiedField == 'bank',
                  onCopy: () => _copy(_bankName, 'bank'),
                  onFullScreen: () => _openValueFullScreen('Bank Name', _bankName),
                ),
                _CopyRowModern(
                  label: 'Account Title',
                  value: _accountTitle,
                  isCopied: copiedField == 'title',
                  onCopy: () => _copy(_accountTitle, 'title'),
                  onFullScreen: () => _openValueFullScreen('Account Title', _accountTitle),
                ),
                _CopyRowModern(
                  label: 'Account Number',
                  value: _accountNumber,
                  isCopied: copiedField == 'account',
                  onCopy: () => _copy(_accountNumber, 'account'),
                  onFullScreen: () => _openValueFullScreen('Account Number', _accountNumber),
                ),
                _CopyRowModern(
                  label: 'IBAN',
                  value: _iban,
                  isCopied: copiedField == 'iban',
                  onCopy: () => _copy(_iban, 'iban'),
                  onFullScreen: () => _openValueFullScreen('IBAN', _iban),
                ),
                _CopyRowModern(
                  label: 'Branch',
                  value: _branch,
                  isCopied: copiedField == 'branch',
                  onCopy: () => _copy(_branch, 'branch'),
                  onFullScreen: () => _openValueFullScreen('Branch', _branch),
                ),

                const SizedBox(height: 6),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final titleMed = theme.textTheme.titleMedium ?? const TextStyle(fontSize: 18, fontWeight: FontWeight.w800);
    final bodyMed = theme.textTheme.bodyMedium ?? const TextStyle(fontSize: 14);
    final bodySmall = theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12);

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverAppBar(
            pinned: true,
            floating: true,
            snap: true,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.maybePop(context),
            ),
            title: Row(
              children: [
                Image.asset(_logoAsset, height: 28),
                const SizedBox(width: 10),
                const Text('Support'),
              ],
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, thickness: 1, color: cs.outlineVariant.withOpacity(0.6)),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HeroCard(
                        title: 'Support JinnTV',
                        subtitle:
                            'Help us continue providing quality Islamic content to the global Muslim community.',
                        primaryCtaText: 'Copy Bank Details',
                        onPrimaryCtaTap: _openBankBottomSheet,
                      ),

                      const SizedBox(height: 18),

                      Text('Why support us', style: titleMed.copyWith(fontWeight: FontWeight.w900)),
                      const SizedBox(height: 8),
                      Text(
                        'Your donations help us create more high-quality Islamic content, maintain our platform, and reach more Muslims worldwide with authentic knowledge.',
                        style: bodyMed.copyWith(height: 1.6),
                      ),

                      const SizedBox(height: 16),

                      LayoutBuilder(
                        builder: (context, c) {
                          final cols = c.maxWidth >= 760 ? 4 : 2;
                          return GridView.count(
                            crossAxisCount: cols,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: cols == 4 ? 1.35 : 1.25,
                            children: const [
                              _FeatureTile(icon: Icons.videocam_rounded, title: 'New Videos'),
                              _FeatureTile(icon: Icons.public_rounded, title: 'Global Reach'),
                              _FeatureTile(icon: Icons.menu_book_rounded, title: 'Free Education'),
                              _FeatureTile(icon: Icons.high_quality_rounded, title: 'Better Quality'),
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 20),

                      Text('Ways to support', style: titleMed.copyWith(fontWeight: FontWeight.w900)),
                      const SizedBox(height: 10),

                      _SectionCard(
                        title: 'Bank transfer',
                        icon: Icons.account_balance_rounded,
                        trailing: TextButton.icon(
                          onPressed: _copyAllBankDetails,
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Copy All'),
                        ),
                        child: Column(
                          children: [
                            _CopyRowModern(
                              label: 'Bank Name',
                              value: _bankName,
                              isCopied: copiedField == 'bank',
                              onCopy: () => _copy(_bankName, 'bank'),
                              onFullScreen: () => _openValueFullScreen('Bank Name', _bankName),
                            ),
                            _CopyRowModern(
                              label: 'Account Title',
                              value: _accountTitle,
                              isCopied: copiedField == 'title',
                              onCopy: () => _copy(_accountTitle, 'title'),
                              onFullScreen: () => _openValueFullScreen('Account Title', _accountTitle),
                            ),
                            _CopyRowModern(
                              label: 'Account Number',
                              value: _accountNumber,
                              isCopied: copiedField == 'account',
                              onCopy: () => _copy(_accountNumber, 'account'),
                              onFullScreen: () => _openValueFullScreen('Account Number', _accountNumber),
                            ),
                            _CopyRowModern(
                              label: 'IBAN',
                              value: _iban,
                              isCopied: copiedField == 'iban',
                              onCopy: () => _copy(_iban, 'iban'),
                              onFullScreen: () => _openValueFullScreen('IBAN', _iban),
                            ),
                            _CopyRowModern(
                              label: 'Branch',
                              value: _branch,
                              isCopied: copiedField == 'branch',
                              onCopy: () => _copy(_branch, 'branch'),
                              onFullScreen: () => _openValueFullScreen('Branch', _branch),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      _SectionCard(
                        title: 'Other ways to help',
                        icon: Icons.volunteer_activism_rounded,
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _BulletLine('Share our videos with family and friends'),
                            _BulletLine('Subscribe to our YouTube channel'),
                            _BulletLine('Leave positive reviews and feedback'),
                            _BulletLine('Volunteer your skills and expertise'),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      Center(
                        child: Column(
                          children: [
                            Text(
                              'May Allah reward you for your generosity and support.',
                              style: bodySmall,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'JazakAllah Khair',
                              style: (theme.textTheme.titleSmall ?? const TextStyle(fontSize: 16))
                                  .copyWith(fontWeight: FontWeight.w900, color: cs.primary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/* --------------------------- UI COMPONENTS --------------------------- */

class _HeroCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String primaryCtaText;
  final VoidCallback onPrimaryCtaTap;

  const _HeroCard({
    required this.title,
    required this.subtitle,
    required this.primaryCtaText,
    required this.onPrimaryCtaTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cs.primary, cs.primaryContainer],
        ),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withOpacity(0.22),
            blurRadius: 18,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.20),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: (theme.textTheme.titleMedium ?? const TextStyle(fontSize: 18)).copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: (theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12)).copyWith(
                    color: Colors.white.withOpacity(0.85),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.22),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: onPrimaryCtaTap,
                    child: Text(primaryCtaText),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      elevation: 0,
      color: cs.surfaceContainerHighest.withOpacity(0.65),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cs.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: cs.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: (theme.textTheme.titleSmall ?? const TextStyle(fontSize: 16)).copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;

  const _FeatureTile({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      elevation: 0,
      color: cs.surfaceContainerHighest.withOpacity(0.55),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: cs.primary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: cs.primary, size: 24),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: (theme.textTheme.bodyMedium ?? const TextStyle(fontSize: 14))
                  .copyWith(fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _CopyRowModern extends StatelessWidget {
  final String label;
  final String value;
  final bool isCopied;
  final VoidCallback onCopy;
  final VoidCallback onFullScreen;

  const _CopyRowModern({
    required this.label,
    required this.value,
    required this.isCopied,
    required this.onCopy,
    required this.onFullScreen,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onCopy();
        },
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: cs.surface.withOpacity(0.65),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.outlineVariant.withOpacity(0.65)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: (theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12)).copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: (theme.textTheme.bodyMedium ?? const TextStyle(fontSize: 14))
                          .copyWith(fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              IconButton(
                tooltip: 'Full screen',
                onPressed: onFullScreen,
                icon: Icon(Icons.open_in_full, color: cs.onSurfaceVariant),
              ),

              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                child: isCopied
                    ? _Pill(
                        key: const ValueKey('copied'),
                        text: 'Copied',
                        icon: Icons.check_rounded,
                      )
                    : _Pill(
                        key: const ValueKey('copy'),
                        text: 'Copy',
                        icon: Icons.copy_rounded,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final IconData icon;

  const _Pill({super.key, required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cs.primary.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.primary.withOpacity(0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: cs.primary),
          const SizedBox(width: 6),
          Text(
            text,
            style: (theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12)).copyWith(
              color: cs.primary,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  final String text;
  const _BulletLine(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.check_circle_rounded, size: 18, color: cs.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: (theme.textTheme.bodyMedium ?? const TextStyle(fontSize: 14)).copyWith(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

/* --------------------------- FULL SCREEN VALUE VIEW --------------------------- */

class _FullScreenValueView extends StatelessWidget {
  final String label;
  final String value;

  const _FullScreenValueView({
    required this.label,
    required this.value,
  });

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Copied: $value'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(label),
        actions: [
          IconButton(
            tooltip: 'Copy',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () => _copy(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.6),
          ),
          child: SelectableText(
            value,
            style: (theme.textTheme.titleLarge ?? const TextStyle(fontSize: 22)).copyWith(
              fontWeight: FontWeight.w900,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}
