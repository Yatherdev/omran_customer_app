import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../presentation/features/notifications/notifications_screen.dart';

/// جرس الإشعارات مع عدّاد غير المقروء.
///
/// نفس مادة زر الرجوع بالظبط: دايرة ٤٠، تعبئة cardTop، بوردر شعرة، وأيقونة ٢٠
/// — نفس وزن الشيفرون. العدّاد جوه الدايرة مش على حافتها: بيتحسب فوق الدايرة
/// في Stack من غير قص، فمابيتقطعش ولا بيعدي حدودها. مساحة اللمس ٤٤ زي مفتاح
/// اللغة اللي جنبه، عشان الاتنين يقفوا على نفس الخط في الهيدر.
class HomeNotificationBell extends ConsumerWidget {
  const HomeNotificationBell({super.key});

  static const double _size = 40;
  static const double _tapTarget = 44;
  static const double _badge = 14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsProvider).valueOrNull ?? 0;
    // التسمية من طبقة الترجمة: في الإنجليزي لازم تقرا إنجليزي زي أي حاجة تانية.
    final label = AppLocalizations.of(context).notifications;
    return Semantics(
      button: true,
      label: unread == 0 ? label : '$label · $unread',
      child: Tooltip(
        message: label,
        child: SizedBox(
          width: _tapTarget,
          height: _tapTarget,
          child: Center(
            child: SizedBox(
              width: _size,
              height: _size,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: Material(
                      color: AppColors.cardTop,
                      shape: const CircleBorder(
                        side: BorderSide(color: AppColors.hairline),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => context.push('/notifications'),
                        child: const Center(
                          child: Icon(
                            Icons.notifications_none,
                            size: AppIconSize.lg,
                            color: AppColors.heading,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // العدّاد على حافة الدايرة من بره: بيتحسب فوق الدايرة في
                  // Stack من غير قص، فمفيش جزء بيتقطع.
                  if (unread > 0)
                    PositionedDirectional(
                      top: -5,
                      end: -3,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: _badge),
                        height: _badge,
                        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.brandOrange,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '$unread',
                          style: AppText.of(context).caption.copyWith(
                                fontSize: AppFont.s10,
                                height: 1,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onPrimary,
                              ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
