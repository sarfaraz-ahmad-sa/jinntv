import 'package:flutter/material.dart';

import 'home.dart';
import 'SearchScreen.dart';
import 'AboutUs.dart';
import 'SupportUs.dart';
import 'widgets/app_bottom_nav.dart';
import 'widgets/More_menu.dart';


class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  static const Color _bg = Color(0xFF0B0F14);

  // Keep pages alive (smooth like Netflix)
  late final List<Widget> _tabs = const [
    HomeScreen(),
    SearchScreen(),
    AboutUsScreen(),
    SupportUsScreen(),
  ];

  // ----- More: Netflix-ish bottom sheet (rounded + dim) -----
  void _openMoreSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      barrierColor: Colors.black.withOpacity(0.60),
      builder: (_) {
        return _MoreSheetWrapper(
          child: const MoreScreen(),
          bg: _bg,
        );
      },
    ).then((_) {
      if (!mounted) return;
      setState(() => _currentIndex = 0);
    });
  }

  // ----- Page transition between tabs (fade + slight slide) -----
  Widget _animatedBody() {
    // clamp because index 4 is "More" (no page)
    final idx = _currentIndex.clamp(0, 3);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) {
        final fade = FadeTransition(opacity: anim, child: child);

        // slight slide from right (Netflix-ish)
        final offsetAnim = Tween<Offset>(
          begin: const Offset(0.04, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));

        return SlideTransition(position: offsetAnim, child: fade);
      },
      child: KeyedSubtree(
        key: ValueKey<int>(idx),
        child: _tabs[idx],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: _animatedBody(),
      bottomNavigationBar: AppBottomNav(
        backgroundColor: _bg,
        currentIndex: _currentIndex,
        onTap: (i) {
          if (i == 4) {
            _openMoreSheet();
            return;
          }
          setState(() => _currentIndex = i);
        },
      ),
    );
  }
}

class _MoreSheetWrapper extends StatelessWidget {
  final Widget child;
  final Color bg;

  const _MoreSheetWrapper({
    required this.child,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final top = h * 0.12; // sheet starts a bit below top

    return Padding(
      padding: EdgeInsets.only(top: top),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        child: Container(
          color: bg,
          child: SafeArea(
            top: false,
            child: child,
          ),
        ),
      ),
    );
  }
}
