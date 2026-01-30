import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/phone_number.dart';

class ContactUsScreen extends StatefulWidget {
  const ContactUsScreen({super.key});

  @override
  State<ContactUsScreen> createState() => _ContactUsScreenState();
}

class _ContactUsScreenState extends State<ContactUsScreen> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _subject = TextEditingController();
  final _message = TextEditingController();

  final _nameNode = FocusNode();
  final _emailNode = FocusNode();
  final _subjectNode = FocusNode();
  final _messageNode = FocusNode();

  bool _submitting = false;
  String? _copiedKey;

  // ✅ Signup-like phone handling
  String _fullPhoneNumber = ''; // +92300...
  PhoneNumber? _phoneObj;

  static const _supportEmail = 'support@jinntv.com';
  static const _supportPhone = '+1 (555) 123-4567';
  static const _supportAddress = '123 Islamic Center, City, Country';

  static const _contactEndpoint = 'https://www.jinntv.com/php_scripts/data.php';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _subject.dispose();
    _message.dispose();

    _nameNode.dispose();
    _emailNode.dispose();
    _subjectNode.dispose();
    _messageNode.dispose();

    super.dispose();
  }

  bool _isValidEmail(String v) {
    final s = v.trim();
    final re = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return re.hasMatch(s);
  }

  Future<void> _copy(String value, String key) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;

    setState(() => _copiedKey = key);

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        content: Text('Copied: $value'),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && _copiedKey == key) setState(() => _copiedKey = null);
    });
  }

  void _openFullScreen(String label, String value) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _FullScreenValueView(label: label, value: value),
      ),
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) return;

    setState(() => _submitting = true);

    try {
      final uri = Uri.parse(_contactEndpoint);

      final body = <String, String>{
        // EXACT KEYS as in contact.php ajax -> data.php
        'contact_name': _name.text.trim(),
        'contactemail': _email.text.trim(),
        'phoneno': _fullPhoneNumber.trim(), // ✅ E164 from IntlPhoneField
        'subject': _subject.text.trim(),
        'message': _message.text.trim(),
        'isApp': '1', // ✅ requested
      };

      final res = await http
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 20));

      if (!mounted) return;

      final server = res.body.trim(); // PHP echoes "1"
      final success = (res.statusCode == 200 && server == '1');

      setState(() => _submitting = false);

      ScaffoldMessenger.of(context).clearSnackBars();

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Message sent successfully!'),
          ),
        );

        _name.clear();
        _email.clear();
        _subject.clear();
        _message.clear();

        // reset phone
        _fullPhoneNumber = '';
        _phoneObj = null;
        setState(() {}); // refresh IntlPhoneField (optional)
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Failed. Server: "$server" (HTTP ${res.statusCode})'),
          ),
        );
      }
    } on TimeoutException {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Request timeout. Please try again.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Error: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final bodySmall = theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12);
    final titleLg =
        theme.textTheme.titleLarge ?? const TextStyle(fontSize: 22, fontWeight: FontWeight.w800);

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
                Image.asset('assets/images/jinn-tv-logo.png', height: 26),
                const SizedBox(width: 10),
                const Text('Contact'),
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
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Form(
                    key: _formKey,
                    child: AbsorbPointer(
                      absorbing: _submitting,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HeroCard(
                            title: 'Get in touch',
                            subtitle:
                                "Have questions or feedback? Send us a message and we’ll respond as soon as possible.",
                            titleStyle: titleLg.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                            subtitleStyle: bodySmall.copyWith(
                              color: Colors.white.withOpacity(0.85),
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 14),

                          _SectionCard(
                            title: 'Contact details',
                            icon: Icons.contact_mail_rounded,
                            child: LayoutBuilder(
                              builder: (context, c) {
                                final isWide = c.maxWidth >= 720;

                                final tiles = <Widget>[
                                  _ActionTile(
                                    icon: Icons.email_rounded,
                                    title: 'Email',
                                    value: _supportEmail,
                                    isCopied: _copiedKey == 'email',
                                    onCopy: () => _copy(_supportEmail, 'email'),
                                    onFullScreen: () => _openFullScreen('Email', _supportEmail),
                                  ),
                                  _ActionTile(
                                    icon: Icons.phone_rounded,
                                    title: 'Phone',
                                    value: _supportPhone,
                                    isCopied: _copiedKey == 'phone',
                                    onCopy: () => _copy(_supportPhone, 'phone'),
                                    onFullScreen: () => _openFullScreen('Phone', _supportPhone),
                                  ),
                                  _ActionTile(
                                    icon: Icons.location_on_rounded,
                                    title: 'Address',
                                    value: _supportAddress,
                                    isCopied: _copiedKey == 'address',
                                    onCopy: () => _copy(_supportAddress, 'address'),
                                    onFullScreen: () => _openFullScreen('Address', _supportAddress),
                                  ),
                                ];

                                if (!isWide) {
                                  return Column(
                                    children: [
                                      for (int i = 0; i < tiles.length; i++) ...[
                                        tiles[i],
                                        if (i != tiles.length - 1) const SizedBox(height: 10),
                                      ]
                                    ],
                                  );
                                }

                                return Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: tiles
                                      .map(
                                        (w) => SizedBox(
                                          width: (c.maxWidth - 12) / 2,
                                          child: w,
                                        ),
                                      )
                                      .toList(),
                                );
                              },
                            ),
                          ),

                          const SizedBox(height: 12),

                          _SectionCard(
                            title: 'Send a message',
                            icon: Icons.edit_rounded,
                            child: Column(
                              children: [
                                _Field(
                                  label: 'Name *',
                                  hint: 'Your full name',
                                  controller: _name,
                                  focusNode: _nameNode,
                                  textInputAction: TextInputAction.next,
                                  keyboardType: TextInputType.name,
                                  onSubmitted: (_) => _emailNode.requestFocus(),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                                ),
                                _Field(
                                  label: 'Email *',
                                  hint: 'your.email@example.com',
                                  controller: _email,
                                  focusNode: _emailNode,
                                  textInputAction: TextInputAction.next,
                                  keyboardType: TextInputType.emailAddress,
                                  onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) return 'Email is required';
                                    if (!_isValidEmail(v)) return 'Enter a valid email';
                                    return null;
                                  },
                                ),

                                // ✅ SIGNUP-LIKE PHONE FIELD (all countries + format + digit rules)
                                _PhoneField(
                                  label: 'Phone (optional)',
                                  initialCountryCode: 'PK',
                                  onChanged: (phone) {
                                    _phoneObj = phone;
                                    _fullPhoneNumber = phone.completeNumber; // +92300...
                                  },
                                  validator: (phone) {
                                    // OPTIONAL FIELD:
                                    // If empty -> ok
                                    if (phone == null) return null;
                                    if (phone.number.trim().isEmpty) return null;

                                    // Per-country validity check (digits/length)
                                    // Some versions: phone.isValidNumber()
                                    // We'll try to use it safely:
                                    try {
                                      final ok = phone.isValidNumber();
                                      if (!ok) return 'Enter a valid phone number';
                                    } catch (_) {
                                      // fallback basic length check if method missing
                                      if (phone.number.trim().length < 7) {
                                        return 'Enter a valid phone number';
                                      }
                                    }
                                    return null;
                                  },
                                ),

                                _Field(
                                  label: 'Subject *',
                                  hint: 'What is this regarding?',
                                  controller: _subject,
                                  focusNode: _subjectNode,
                                  textInputAction: TextInputAction.next,
                                  onSubmitted: (_) => _messageNode.requestFocus(),
                                  validator: (v) => (v == null || v.trim().isEmpty)
                                      ? 'Subject is required'
                                      : null,
                                ),
                                _Field(
                                  label: 'Message *',
                                  hint: 'Tell us more…',
                                  controller: _message,
                                  focusNode: _messageNode,
                                  textInputAction: TextInputAction.newline,
                                  maxLines: 5,
                                  keyboardType: TextInputType.multiline,
                                  validator: (v) => (v == null || v.trim().isEmpty)
                                      ? 'Message is required'
                                      : null,
                                ),
                                const SizedBox(height: 6),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: _submitting ? null : _submit,
                                    icon: _submitting
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : const Icon(Icons.send_rounded),
                                    label: Text(_submitting ? 'Sending…' : 'Send message'),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 18),

                          Center(
                            child: Text(
                              'We typically respond within 24–48 hours.',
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
  final TextStyle titleStyle;
  final TextStyle subtitleStyle;

  const _HeroCard({
    required this.title,
    required this.subtitle,
    required this.titleStyle,
    required this.subtitleStyle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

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
            color: cs.primary.withOpacity(0.20),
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
            child: const Icon(Icons.support_agent_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: titleStyle),
                const SizedBox(height: 6),
                Text(subtitle, style: subtitleStyle),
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
                  style: (theme.textTheme.titleSmall ?? const TextStyle(fontSize: 16))
                      .copyWith(fontWeight: FontWeight.w900),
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

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final bool isCopied;
  final VoidCallback onCopy;
  final VoidCallback onFullScreen;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.isCopied,
    required this.onCopy,
    required this.onFullScreen,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onCopy();
      },
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: cs.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: (theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12))
                        .copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    style: (theme.textTheme.bodyMedium ?? const TextStyle(fontSize: 14))
                        .copyWith(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Full screen',
              icon: Icon(Icons.open_in_full, color: cs.onSurfaceVariant),
              onPressed: onFullScreen,
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
              child: isCopied
                  ? const _Pill(key: ValueKey('copied'), text: 'Copied', icon: Icons.check_rounded)
                  : const _Pill(key: ValueKey('copy'), text: 'Copy', icon: Icons.copy_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? Function(String?)? validator;
  final TextInputType keyboardType;
  final int maxLines;
  final TextInputAction textInputAction;
  final void Function(String)? onSubmitted;

  const _Field({
    required this.label,
    required this.hint,
    required this.controller,
    required this.focusNode,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: (theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12))
                .copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            focusNode: focusNode,
            validator: validator,
            keyboardType: keyboardType,
            maxLines: maxLines,
            textInputAction: textInputAction,
            onFieldSubmitted: onSubmitted,
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: cs.surface.withOpacity(0.65),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.65)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.65)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: cs.primary.withOpacity(0.9), width: 1.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhoneField extends StatelessWidget {
  final String label;
  final String initialCountryCode;
  final void Function(PhoneNumber phone) onChanged;
  final String? Function(PhoneNumber?)? validator;

  const _PhoneField({
    required this.label,
    required this.initialCountryCode,
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: (theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12))
                .copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
          IntlPhoneField(
            initialCountryCode: initialCountryCode,
            dropdownIconPosition: IconPosition.trailing,
            style: TextStyle(color: cs.onSurface),
            decoration: InputDecoration(
              hintText: 'Enter phone number',
              filled: true,
              fillColor: cs.surface.withOpacity(0.65),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.65)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.65)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: cs.primary.withOpacity(0.9), width: 1.6),
              ),
            ),
            onChanged: onChanged,
            validator: validator,
          ),
        ],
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
    final cs = Theme.of(context).colorScheme;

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
            color: cs.surfaceContainerHighest.withOpacity(0.6),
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
