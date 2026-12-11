import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';

/// The shared four destinations used by the shell and pushed attendee states.
const epMainNavItems = <EPBottomNavItem>[
  EPBottomNavItem(
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    label: 'Discover',
  ),
  EPBottomNavItem(
    icon: Icons.confirmation_number_outlined,
    selectedIcon: Icons.confirmation_number_rounded,
    label: 'Tickets',
  ),
  EPBottomNavItem(
    icon: Icons.notifications_none_rounded,
    selectedIcon: Icons.notifications_rounded,
    label: 'Notifications',
  ),
  EPBottomNavItem(
    icon: Icons.person_outline_rounded,
    selectedIcon: Icons.person_rounded,
    label: 'Profile',
  ),
];

/// The single EventPulse bottom dock. Its appearance is shared across roles;
/// the active tab is the only selected-state difference.
class EPBottomNav extends StatelessWidget {
  const EPBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<EPBottomNavItem> items;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AppDimensions.bottomNavHeight,
        ),
        decoration: BoxDecoration(
          color: AppColors.deepTeal,
          borderRadius: BorderRadius.circular(30),
          boxShadow: AppColors.dockShadow,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _NavCell(
                  item: items[i],
                  selected: i == currentIndex,
                  onTap: () => onTap(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class EPBottomNavItem {
  const EPBottomNavItem({
    required this.icon,
    this.selectedIcon,
    required this.label,
  });
  final IconData icon;
  final IconData? selectedIcon;
  final String label;
}

class _NavCell extends StatelessWidget {
  const _NavCell({
    required this.item,
    required this.selected,
    required this.onTap,
  });
  final EPBottomNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: MediaQuery.of(context).disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  width: 52,
                  height: 32,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.mint : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    selected ? item.selectedIcon ?? item.icon : item.icon,
                    size: 21,
                    color: selected ? AppColors.deepTeal : AppColors.paleMint,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.label,
                  style: AppTextStyles.caption.copyWith(
                    color: selected ? AppColors.white : AppColors.paleMint,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  maxLines: 2,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
