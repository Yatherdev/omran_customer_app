import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/formatters.dart';
import '../core/theme/theme.dart';
import '../l10n/app_localizations.dart';
import '../presentation/features/notifications/notifications_screen.dart'
    show unreadNotificationsProvider;

/// جرس الإشعارات في هيدر الشاشات: دايرة كريمي بحد رفيع، وعدّاد برتقالي صغير
/// فوق يمين. الإشعارات محلية (مفيش push) — العدد بييجي من جدول notifications
/// نفسه، وبيتحدّث مع كل قراءة للجدول.
class AppBellButton extends ConsumerWidget {
  const AppBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsProvider).valueOrNull ?? 0;
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: unread == 0
          ? l10n.notifications
          : l10n.notificationsUnread('$unread'),
      child: SizedBox(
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
                      size: AppIconSize.xl,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s5,
                    vertical: AppSpace.s1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.brandOrange,
                    borderRadius: BorderRadius.circular(AppRadius.row),
                  ),
                  child: Text(
                    formatCountAr(unread),
                    textAlign: TextAlign.center,
                    style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                      color: AppColors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
