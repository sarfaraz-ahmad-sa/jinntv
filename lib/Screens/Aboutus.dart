import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  static const _heroAsset = 'assets/images/about-hero.png';

  static const _mission =
      "JinnTV is dedicated to providing high-quality Islamic content that educates, inspires, and strengthens the faith of Muslims worldwide. We believe in making authentic Islamic knowledge accessible to everyone, regardless of their location or background.";

  static const _vision =
      "We envision a world where Islamic knowledge is easily accessible to all Muslims, helping them deepen their understanding of Islam and practice their faith with confidence and clarity. Through our platform, we aim to build a global community of learners and seekers of knowledge.";

  static const _team =
      "JinnTV is powered by a dedicated team of Islamic scholars, content creators, and technology experts who work together to bring you the best Islamic content. Our team is committed to maintaining the highest standards of authenticity and quality.";

  static const _values = <_ValueItem>[
    _ValueItem('Authenticity', 'All content is verified by Islamic scholars'),
    _ValueItem('Accessibility', 'Making knowledge available to everyone'),
    _ValueItem('Quality', 'High-quality production and presentation'),
    _ValueItem('Community', 'Building a supportive learning community'),
  ];

  static const _stats = <_StatItem>[
    _StatItem('500+', 'Videos'),
    _StatItem('100K+', 'Subscribers'),
    _StatItem('50+', 'Countries'),
    _StatItem('10M+', 'Views'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),
      appBar: _TopBar(
        title: 'About JinnTV',
        onBack: () => Navigator.maybePop(context),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          children: [
            // Hero
            _Card(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        _heroAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: isDark
                              ? const Color(0xFF111827)
                              : const Color(0xFFF3F4F6),
                        ),
                      ),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Color(0xE6000000),
                              Color(0x00000000),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 18,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'JinnTV',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Authentic Islamic stories, series & kids content.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withOpacity(0.85),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 18),

            _Section(title: 'Our Mission', child: _Paragraph(_mission)),
            const SizedBox(height: 16),
            _Section(title: 'Our Vision', child: _Paragraph(_vision)),
            const SizedBox(height: 16),

            _Section(
              title: 'Our Values',
              child: Column(
                children: _values
                    .map((v) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _InfoTile(
                            title: v.title,
                            subtitle: v.description,
                            accent: theme.colorScheme.primary,
                          ),
                        ))
                    .toList(),
              ),
            ),

            const SizedBox(height: 16),
            _Section(title: 'Our Team', child: _Paragraph(_team)),
            const SizedBox(height: 16),

            _Section(
              title: 'Our Stats',
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _stats.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.25,
                ),
                itemBuilder: (context, i) => _StatCard(item: _stats[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ValueItem {
  final String title;
  final String description;
  const _ValueItem(this.title, this.description);
}

class _StatItem {
  final String value;
  final String label;
  const _StatItem(this.value, this.label);
}

// class _TopBar extends StatelessWidget implements PreferredSizeWidget {
//   final String title;
//   final VoidCallback onBack;

//   const _TopBar({required this.title, required this.onBack});

//   @override
//   Size get preferredSize => const Size.fromHeight(kToolbarHeight);

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     return AppBar(
//       backgroundColor: theme.appBarTheme.backgroundColor,
//       elevation: 0,
//       leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: onBack),
//       title: Text(title),
//       centerTitle: true,
//     );
//   }
// }
// ✅ Replace your _TopBar with this version (logo + centered title)

class _TopBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback onBack;

  // ✅ your logo path
  static const String _logoAsset = 'assets/images/logo.png';

  const _TopBar({required this.title, required this.onBack});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      backgroundColor: theme.appBarTheme.backgroundColor,
      elevation: 0,

      // back button
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: onBack,
      ),

      // ✅ logo + title (YouTube style)
      titleSpacing: 0,
      title: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
           child: Image.asset('assets/images/jinn-tv-logo.png', height: 40),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),

      centerTitle: true,
    );
  }
}


class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}

class _Paragraph extends StatelessWidget {
  final String text;
  const _Paragraph(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.6));
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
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
      ),
      padding: const EdgeInsets.all(12),
      child: child,
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color accent;
  const _InfoTile({required this.title, required this.subtitle, required this.accent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: isDark ? const Color(0xFF111827) : Colors.white,
        border: Border.all(color: isDark ? Colors.transparent : const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall?.copyWith(color: accent, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(height: 1.45)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final _StatItem item;
  const _StatCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF7E22CE), Color(0xFF6B21A8)]
              : [theme.colorScheme.primary, theme.colorScheme.primaryContainer],
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(item.value,
              style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(item.label, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}
