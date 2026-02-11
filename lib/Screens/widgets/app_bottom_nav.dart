import 'dart:ui';
import 'package:flutter/material.dart';

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  final Color backgroundColor;
  final Color selectedItemColor;
  final Color unselectedItemColor;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.backgroundColor,
    this.selectedItemColor = Colors.white,
    this.unselectedItemColor = Colors.white54,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    final items = const [
      _NavItem(Icons.home_outlined, Icons.home, 'Home'),
      _NavItem(Icons.search_outlined, Icons.search, 'Search'),
      _NavItem(Icons.info_outline, Icons.info, 'About'),
      _NavItem(Icons.favorite_border, Icons.favorite, 'Support'),
      _NavItem(Icons.more_horiz, Icons.more_horiz, 'More'),
    ];

    // ✅ bar height = enough space + safe area
    final barHeight = 72.0 + (bottomPad > 0 ? 6.0 : 0.0);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: backgroundColor.withOpacity(0.82),
            border: Border(top: BorderSide(color: Colors.white.withOpacity(0.10))),
            boxShadow: [
              BoxShadow(
                blurRadius: 18,
                offset: const Offset(0, -6),
                color: Colors.black.withOpacity(0.25),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: barHeight,
              child: Row(
                children: List.generate(items.length, (i) {
                  final it = items[i];
                  final selected = i == currentIndex;

                  return Expanded(
                    child: InkWell(
                      onTap: () => onTap(i),
                      splashColor: Colors.white.withOpacity(0.06),
                      highlightColor: Colors.white.withOpacity(0.04),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        // ✅ reduce margin so it fits
                        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                        // ✅ reduce padding so Column fits
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: selected ? Colors.white.withOpacity(0.12) : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          border: selected
                              ? Border.all(color: Colors.white.withOpacity(0.10))
                              : null,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                              scale: selected ? 1.12 : 1.0,
                              child: Icon(
                                selected ? it.activeIcon : it.icon,
                                size: 22,
                                color: selected ? selectedItemColor : unselectedItemColor,
                              ),
                            ),
                            const SizedBox(height: 3),
                            // ✅ text line-height tight to avoid overflow
                            Text(
                              it.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                height: 1.0,
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                color: selected ? selectedItemColor : unselectedItemColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem(this.icon, this.activeIcon, this.label);
}
