import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

/// Bottom navigation, 62px, four tabs: الرئيسية، طلباتي، المحادثات، حسابي.
class AppTabBar extends StatelessWidget {
  const AppTabBar({super.key, required this.currentIndex, required this.onChanged});

  final int currentIndex;
  final ValueChanged<int> onChanged;

  static const _items = [
    (Icons.home_outlined, 'الرئيسية'),
    (Icons.assignment_outlined, 'طلباتي'),
    (Icons.chat_bubble_outline, 'المحادثات'),
    (Icons.person_outline, 'حسابي'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSize.tabBar,
      decoration: const BoxDecoration(
        color: AppColors.paperAlt,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: List.generate(_items.length, (i) {
          final on = i == currentIndex;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(i),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_items[i].$1, size: 19, color: on ? AppColors.ink : AppColors.ink3),
                  const SizedBox(height: 2),
                  Text(
                    _items[i].$2,
                    style: AppType.pill.copyWith(
                      color: on ? AppColors.ink : AppColors.ink3,
                      fontWeight: on ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
