import 'package:flutter/material.dart';
import '../core/theme/theme.dart';


/// Customer bottom navigation. Item count and icons come from the app;
/// labels are Arabic strings supplied by the caller.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppNavItem> items;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: onTap,
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.inputFill,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
          color: states.contains(WidgetState.selected)
              ? AppColors.navActive
              : AppColors.navIdle),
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

class AppNavItem {
  const AppNavItem({
    required this.label,
    required this.icon,
    this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData? selectedIcon;
}
