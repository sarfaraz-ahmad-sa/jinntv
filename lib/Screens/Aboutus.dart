import 'package:flutter/material.dart';
import 'widgets/dynamic_app_bar.dart';

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: const Text('About Us'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Hero Image
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/images/about-hero.png',
              height: 200,
              fit: BoxFit.cover,
            ),
          ),

          const SizedBox(height: 24),

          _sectionTitle(context, 'Our Mission'),
          _paragraph(
            context,
            'JinnTV is dedicated to providing high-quality Islamic content '
            'that educates, inspires, and strengthens the faith of Muslims '
            'worldwide.',
          ),

          const SizedBox(height: 24),

          _sectionTitle(context, 'Our Vision'),
          _paragraph(
            context,
            'We envision a world where Islamic knowledge is easily accessible '
            'to all Muslims and helps them practice their faith with confidence.',
          ),

          const SizedBox(height: 24),

          _sectionTitle(context, 'Our Values'),
          const SizedBox(height: 12),

          _valueCard(
            context,
            title: 'Authenticity',
            subtitle: 'All content is verified by Islamic scholars',
          ),
          _valueCard(
            context,
            title: 'Accessibility',
            subtitle: 'Making knowledge available to everyone',
          ),
          _valueCard(
            context,
            title: 'Quality',
            subtitle: 'High-quality production and presentation',
          ),
          _valueCard(
            context,
            title: 'Community',
            subtitle: 'Building a supportive learning community',
          ),

          const SizedBox(height: 24),

          _sectionTitle(context, 'Our Team'),
          _paragraph(
            context,
            'JinnTV is powered by Islamic scholars, content creators, and '
            'technology experts committed to authenticity and quality.',
          ),

          const SizedBox(height: 24),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: const [
              _StatCard(value: '500+', label: 'Videos'),
              _StatCard(value: '100K+', label: 'Subscribers'),
              _StatCard(value: '50+', label: 'Countries'),
              _StatCard(value: '10M+', label: 'Views'),
            ],
          ),
        ],
      ),
    );
  }

  // ================= HELPERS =================

  Widget _sectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
    );
  }

  Widget _paragraph(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.6),
      ),
    );
  }

  Widget _valueCard(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF0F172A), const Color(0xFF020617)]
              : [
                  theme.colorScheme.primary.withOpacity(0.12),
                  theme.colorScheme.primary.withOpacity(0.05),
                ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

// ================= STATS CARD =================

class _StatCard extends StatelessWidget {
  final String value;
  final String label;

  const _StatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF7E22CE), const Color(0xFF6B21A8)]
              : [
                  theme.colorScheme.primary,
                  theme.colorScheme.primaryContainer,
                ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
