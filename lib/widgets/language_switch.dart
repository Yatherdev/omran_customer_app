import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/locale_controller.dart';
import '../core/theme/theme.dart';
import '../l10n/app_localizations.dart';

/// مفتاح اللغة: بيضة واحدة فيها علم دائري وكود اللغة اللي التطبيق عليها
/// دلوقتي. الضغط بيحوّل للتانية. العلم مرسوم بـCustomPainter عشان يفضل حاد
/// عند ٢٠ بكسل من غير أي ملف صورة أو اعتماد على خط الإيموجي.
///
/// نفس مادة زر الرجوع بالظبط: ارتفاع ٤٠، تعبئة cardTop، وبوردر شعرة.
class OmranLanguageSwitch extends ConsumerWidget {
  const OmranLanguageSwitch({super.key});

  /// ارتفاع الشكل نفسه: ٤٠ زي زر الرجوع بالظبط، ومساحة اللمس ٤٤ حواليه.
  static const double height = 40;
  static const double tapTarget = 44;
  static const double _flagSize = 20;
  static const double _flagRing = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final l10n = AppLocalizations.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = reduceMotion ? Duration.zero : _motion;

    return Semantics(
      button: true,
      label: l10n.languageSwitchLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // التغيير بيحصل فورًا؛ الأنيميشن زينة فوقه مش شرط ليه.
        onTap: () =>
            ref.read(localeControllerProvider.notifier).setLanguage(isArabic ? 'en' : 'ar'),
        child: SizedBox(
          height: tapTarget,
          child: Center(
            widthFactor: 1,
            child: Container(
              height: height,
              // العربي بياخد مساحة أكبر حوالين «ع»: الحرف عنده مفيش صاعد ولا
              // نازل زي «En»، فبيبان أصغر من حجمه الحقيقي.
              padding: EdgeInsetsDirectional.only(
                start: isArabic ? 9 : 8,
                end: isArabic ? 14 : 12,
              ),
              decoration: BoxDecoration(
                color: AppColors.cardTop,
                borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
                border: Border.all(color: AppColors.hairline),
              ),
              child: _SwitchContent(isArabic: isArabic, duration: duration),
            ),
          ),
        ),
      ),
    );
  }
}

const Duration _motion = Duration(milliseconds: 200);

/// العلم والكود اللي بيتقلبوا في الزجاج.
class _SwitchContent extends StatelessWidget {
  const _SwitchContent({required this.isArabic, required this.duration});

  final bool isArabic;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.center,
        children: [...previous, if (current != null) current],
      ),
      child: Row(
        key: ValueKey<bool>(isArabic),
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(OmranLanguageSwitch._flagRing),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: AppColors.hairline, width: 0.5),
            ),
            child: ClipOval(
              child: SizedBox(
                width: OmranLanguageSwitch._flagSize,
                height: OmranLanguageSwitch._flagSize,
                child: CustomPaint(painter: _FlagPainter(isArabic ? _Flag.egypt : _Flag.us)),
              ),
            ),
          ),
          SizedBox(width: isArabic ? 10 : 9),
          Text(
            isArabic ? 'ع' : 'En',
            style: AppText.of(context).caption.copyWith(
                  fontSize: isArabic ? 16 : 14,
                  height: 1,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                  color: AppColors.heading,
                ),
          ),
        ],
      ),
    );
  }
}

enum _Flag { egypt, us }

class _FlagPainter extends CustomPainter {
  _FlagPainter(this.flag);
  final _Flag flag;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = true;
    final w = size.width;
    final h = size.height;
    if (flag == _Flag.egypt) {
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h / 3), p..color = AppColors.flagEgRed);
      canvas.drawRect(Rect.fromLTWH(0, h / 3, w, h / 3), p..color = AppColors.flagEgWhite);
      canvas.drawRect(Rect.fromLTWH(0, h * 2 / 3, w, h / 3), p..color = AppColors.flagEgBlack);
      // النسر الذهبي: علامة صغيرة في النص، مش تفصيل — الحجم مش هيسمح أكتر.
      canvas.drawCircle(Offset(w / 2, h / 2), w * 0.13, p..color = AppColors.flagEgGold);
    } else {
      // العلم الأمريكي: تلتاشر خط أحمر/أبيض وكانتون أزرق بنجوم. عند 16 بكسل
      // الخطوط بتتقسم على 13 بالظبط والنجوم نقاط صغيرة، مش تفصيل.
      final stripe = h / 13;
      for (var i = 0; i < 13; i++) {
        canvas.drawRect(
          Rect.fromLTWH(0, i * stripe, w, stripe + 0.5),
          p..color = i.isEven ? AppColors.flagUsRed : AppColors.flagUsWhite,
        );
      }
      final canton = Rect.fromLTWH(0, 0, w * 0.42, stripe * 7);
      canvas.drawRect(canton, p..color = AppColors.flagUsBlue);
      final star = Paint()..color = AppColors.flagUsWhite..isAntiAlias = true;
      for (var r = 0; r < 3; r++) {
        for (var c = 0; c < 3; c++) {
          canvas.drawCircle(
            Offset(canton.width * (0.22 + c * 0.28), canton.height * (0.25 + r * 0.25)),
            w * 0.035,
            star,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_FlagPainter old) => old.flag != flag;
}
