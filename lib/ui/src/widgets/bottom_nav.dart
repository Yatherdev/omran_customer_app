import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/typography.dart';

/// Customer bottom navigation. Item count and icons come from the app;
/// labels are Arabic strings supplied by the caller.
class OmranBottomNav extends StatelessWidget {
  const OmranBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<OmranNavItem> items;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: onTap,
      backgroundColor: OmranColors.white,
      indicatorColor: OmranColors.oak200,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => OmranText.tiny.copyWith(
          color: states.contains(WidgetState.selected)
              ? OmranColors.buttonBrown
              : OmranColors.textBrown,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w400,
        ),
      ),
      destinations: [
        for (final item in items)
          NavigationDestination(
            icon: Icon(item.icon),
            selectedIcon: Icon(item.selectedIcon ?? item.icon),
            label: item.label,
          ),
      ],
    );
  }
}

class OmranNavItem {
  const OmranNavItem({
    required this.label,
    required this.icon,
    this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData? selectedIcon;
}
