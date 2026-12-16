import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/formatters.dart';
import '../features/notifications/notifications_screen.dart'
    show unreadNotificationsProvider;
import '../theme/colors.dart';
import '../theme/typography.dart';

/// جرس الإشعارات في هيدر الشاشات: دايرة كريمي بحد رفيع، وعدّاد برتقالي صغير
/// فوق يمين. الإشعارات محلية (مفيش push) — العدد بييجي من جدول notifications
/// نفسه، وبيتحدّث مع كل قراءة للجدول.
class AppBellButton extends ConsumerWidget {
  const AppBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsProvider).valueOrNull ?? 0;
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Material(
              color: AppColors.surface,
              shape: const CircleBorder(
                side: BorderSide(color: AppColors.hairline),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => context.push('/notifications'),
                child: const Center(
                  child: Icon(
                    Icons.notifications_none,
                    size: 22,
                    color: AppColors.heading,
                  ),
                ),
              ),
            ),
          ),
          if (unread > 0)
            PositionedDirectional(
              top: -2,
              end: -2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 20),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.brandOrange,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  formatCountAr(unread),
                  textAlign: TextAlign.center,
                  style: AppText.tiny.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
