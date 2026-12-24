import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../utils/platform_utils.dart';

class AppBottomNavItem {
  final String label;
  final Widget icon;
  final Widget? activeIcon;

  const AppBottomNavItem({
    required this.label,
    required this.icon,
    this.activeIcon,
  });
}

class AppBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppBottomNavItem> items;
  final Color? backgroundColor;
  final Color? selectedItemColor;
  final Color? unselectedItemColor;

  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.backgroundColor,
    this.selectedItemColor,
    this.unselectedItemColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isIOS = AppPlatform.isIOS(context);

    final selectedColor = selectedItemColor ?? AppColors.primary;
    final unselectedColor = unselectedItemColor ??
        (isDark ? AppColors.textSecondaryDark : Colors.grey.shade600);
    final bg = backgroundColor ?? Theme.of(context).cardColor;

    if (isIOS) {
      return Container(
        decoration: BoxDecoration(
          color: bg.withValues(alpha: 0.85),
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 0.5,
            ),
          ),
        ),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: CupertinoTabBar(
              currentIndex: currentIndex,
              onTap: onTap,
              backgroundColor: Colors.transparent,
              activeColor: selectedColor,
              inactiveColor: unselectedColor,
              items: items.map((item) {
                return BottomNavigationBarItem(
                  icon: item.icon,
                  activeIcon: item.activeIcon ?? item.icon,
                  label: item.label,
                );
              }).toList(),
            ),
          ),
        ),
      );
    }

    // Android Material Navigation Bar
    return Container(
      decoration: BoxDecoration(
        color: bg,
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: currentIndex.clamp(0, items.length - 1),
        onDestinationSelected: onTap,
        backgroundColor: bg,
        indicatorColor: selectedColor.withValues(alpha: 0.15),
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        destinations: items.map((item) {
          return NavigationDestination(
            icon: item.icon,
            selectedIcon: item.activeIcon ?? item.icon,
            label: item.label,
          );
        }).toList(),
      ),
    );
  }
}
