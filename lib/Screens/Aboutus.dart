import 'package:flutter/material.dart';

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  static const _logoAsset = 'assets/images/jinn-tv-logo.png';
  static const _heroAsset = 'assets/images/about-hero.png';

  static const _mission =
      "JinnTV is dedicated to providing high-quality Islamic content that educates, inspires, and strengthens the faith of Muslims worldwide. We believe in making authentic Islamic knowledge accessible to everyone, regardless of their location or background.";

  static const _vision =
      "We envision a world where Islamic knowledge is easily accessible to all Muslims, helping them deepen their understanding of Islam and practice their faith with confidence and clarity. Through our platform, we aim to build a global community of learners and seekers of knowledge.";

  static const _team =
      "JinnTV is powered by a dedicated team of Islamic scholars, content creators, and technology experts who work together to bring you the best Islamic content. Our team is committed to maintaining the highest standards of authenticity and quality.";

  static const _values = <_ValueItem>[
    _ValueItem(Icons.verified_rounded, 'Authenticity', 'All content is verified by Islamic scholars'),
    _ValueItem(Icons.language_rounded, 'Accessibility', 'Making knowledge available to everyone'),
    _ValueItem(Icons.high_quality_rounded, 'Quality', 'High-quality production and presentation'),
    _ValueItem(Icons.groups_rounded, 'Community', 'Building a supportive learning community'),
  ];

  static const _stats = <_StatItem>[
    _StatItem('500+', 'Videos', Icons.videocam_rounded),
    _StatItem('100K+', 'Subscribers', Icons.people_alt_rounded),
    _StatItem('50+', 'Countries', Icons.public_rounded),
    _StatItem('10M+', 'Views', Icons.visibility_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final bodySmall = theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12);
    final bodyMed = theme.textTheme.bodyMedium ?? const TextStyle(fontSize: 14);
    final titleSm = theme.textTheme.titleSmall ?? const TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
    final titleLg = theme.textTheme.titleLarge ?? const TextStyle(fontSize: 22, fontWeight: FontWeight.w800);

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
                Image.asset(_logoAsset, height: 26),
                const SizedBox(width: 10),
                const Text('About'),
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
                  child: _Appear(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _HeroHeaderImproved(
                          imageAsset: _heroAsset,
                          title: 'JinnTV',
                          subtitle: 'Authentic Islamic knowledge for everyone, everywhere.',
                          titleStyle: titleLg.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.2,
                          ),
                          subtitleStyle: bodySmall.copyWith(
                            color: Colors.white.withOpacity(0.88),
                            height: 1.35,
                          ),
                        ),

                        const SizedBox(height: 14),

                        _SectionCard(
                          title: 'Our Mission',
                          icon: Icons.flag_rounded,
                          child: _Paragraph(
                            _mission,
                            style: bodyMed.copyWith(height: 1.65),
                          ),
                        ),

                        const SizedBox(height: 12),

                        _SectionCard(
                          title: 'Our Vision',
                          icon: Icons.visibility_rounded,
                          child: _Paragraph(
                            _vision,
                            style: bodyMed.copyWith(height: 1.65),
                          ),
                        ),

                        const SizedBox(height: 12),

                        _SectionCard(
                          title: 'Our Values',
                          icon: Icons.stars_rounded,
                          child: LayoutBuilder(
                            builder: (context, c) {
                              final wide = c.maxWidth >= 680;
                              if (wide) {
                                return GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _values.length,
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: 2.4,
                                  ),
                                  itemBuilder: (_, i) => _ValueTile(item: _values[i]),
                                );
                              }
                              return Column(
                                children: _values
                                    .map((v) => Padding(
                                          padding: const EdgeInsets.only(bottom: 10),
                                          child: _ValueTile(item: v),
                                        ))
                                    .toList(),
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 12),

                        _SectionCard(
                          title: 'Our Team',
                          icon: Icons.groups_rounded,
                          child: _Paragraph(
                            _team,
                            style: bodyMed.copyWith(height: 1.65),
                          ),
                        ),

                        const SizedBox(height: 12),

                        _SectionCard(
                          title: 'Our Stats',
                          icon: Icons.insights_rounded,
                          child: LayoutBuilder(
                            builder: (context, c) {
                              final w = c.maxWidth;
                              final cols = w >= 760 ? 4 : 2;
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _stats.length,
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: cols == 4 ? 1.55 : 1.35,
                                ),
                                itemBuilder: (context, i) => _StatTile(
                                  item: _stats[i],
                                  valueStyle: titleLg.copyWith(fontWeight: FontWeight.w900),
                                  labelStyle: bodySmall.copyWith(color: cs.onSurfaceVariant),
                                ),
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 18),

                        Center(
                          child: Text(
                            '© Ishara Foundation',
                            style: bodySmall.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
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

/* --------------------------- DATA MODELS --------------------------- */

class _ValueItem {
  final IconData icon;
  final String title;
  final String description;
  const _ValueItem(this.icon, this.title, this.description);
}

class _StatItem {
  final String value;
  final String label;
  final IconData icon;
  const _StatItem(this.value, this.label, this.icon);
}

/* --------------------------- SIMPLE ANIMATION --------------------------- */

class _Appear extends StatefulWidget {
  final Widget child;
  const _Appear({required this.child});

  @override
  State<_Appear> createState() => _AppearState();
}

class _AppearState extends State<_Appear> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.02),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

/* --------------------------- UI COMPONENTS --------------------------- */

class _HeroHeaderImproved extends StatelessWidget {
  final String imageAsset;
  final String title;
  final String subtitle;
  final TextStyle titleStyle;
  final TextStyle subtitleStyle;

  const _HeroHeaderImproved({
    required this.imageAsset,
    required this.title,
    required this.subtitle,
    required this.titleStyle,
    required this.subtitleStyle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: cs.surfaceContainerHighest.withOpacity(0.60),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // hero image
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.asset(
                imageAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: cs.surfaceContainerHighest,
                  alignment: Alignment.center,
                  child: Text(
                    'Hero Image',
                    style: (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),

            // stronger gradient for readability
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.72),
                      Colors.black.withOpacity(0.24),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: cs.primary.withOpacity(0.22),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.18)),
                    ),
                    child: const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: titleStyle),
                        const SizedBox(height: 4),
                        Text(subtitle, style: subtitleStyle),
                      ],
                    ),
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

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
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
                Text(
                  title,
                  style: (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(fontWeight: FontWeight.w900),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  final String text;
  final TextStyle style;
  const _Paragraph(this.text, {required this.style});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: style);
  }
}

class _ValueTile extends StatelessWidget {
  final _ValueItem item;
  const _ValueTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface.withOpacity(0.65),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.65)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: cs.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(item.icon, color: cs.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  style: (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
                    height: 1.35,
                    color: cs.onSurfaceVariant,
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

class _StatTile extends StatelessWidget {
  final _StatItem item;
  final TextStyle valueStyle;
  final TextStyle labelStyle;

  const _StatTile({
    required this.item,
    required this.valueStyle,
    required this.labelStyle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface.withOpacity(0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.65)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: cs.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(item.icon, color: cs.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.value, style: valueStyle),
                const SizedBox(height: 2),
                Text(item.label, style: labelStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
