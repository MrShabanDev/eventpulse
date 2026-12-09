import 'package:flutter/material.dart';

import '../ep/ep_bottom_nav.dart';

/// Compatibility adapter: all rendering lives in the one [EPBottomNav].
class CustomBottomNavItem extends EPBottomNavItem {
  const CustomBottomNavItem({
    required super.icon,
    required IconData selectedIcon,
    required super.label,
  }) : super(selectedIcon: selectedIcon);
}

class CustomBottomNavigationBar extends StatelessWidget {
  const CustomBottomNavigationBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<CustomBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) =>
      EPBottomNav(items: items, currentIndex: currentIndex, onTap: onTap);
}
