// دايلوج «الجديد في النسخة»: بيظهر مرة واحدة بعد السبراش، لكل نسخة.
//
// الحركة: اللوجو بيدخل الأول بحركة السبراش نفسها (AuthLockup، مش نسخة
// منها)، وبعدها المحتوى بيطلع سطر ورا سطر. مفيش أي حاجة بتلف. مع تقليل
// الحركة بيستقر على آخر فريم على طول.
//
// الشكل: OmranDialog نفسه بمدخل رأس مخصّص، مش ستايل دايلوج تاني.

import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/whats_new.dart';
import '../../../widgets/omran_dialogs.dart';
import '../auth/widgets/auth_display.dart';

/// بيعرض الدايلوج ويرجّع لما يتقفل.
Future<void> showWhatsNewDialog(
  BuildContext context, {
  required WhatsNewRelease release,
  required String languageCode,
}) {
  // مقاس الخط وقرار الحركة بيتاخدوا من الشاشة اللي فتحت الدايلوج، مش من
  // الـoverlay: نفس اللي العميل شايفه على الشاشة، مش إعداد تاني.
  final media = MediaQuery.of(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: release.title(languageCode),
    barrierColor: AppColors.scrim.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (_, __, ___) => const SizedBox.shrink(),
    transitionBuilder: (context, animation, _, __) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
          child: MediaQuery(
            data: media,
            child: WhatsNewDialog(
              release: release,
              languageCode: languageCode,
            ),
          ),
        ),
      );
    },
  );
}

class WhatsNewDialog extends StatefulWidget {
  const WhatsNewDialog({
    super.key,
    required this.release,
    required this.languageCode,
  });

  final WhatsNewRelease release;
  final String languageCode;

  @override
  State<WhatsNewDialog> createState() => _WhatsNewDialogState();
}

class _WhatsNewDialogState extends State<WhatsNewDialog>
    with SingleTickerProviderStateMixin {
  /// مقاس اللوجو جوه الدايلوج. ٢٤٢ بتاعة السبراش كبيرة هنا: الدايلوج عرضه
  /// ٣٨٠ كحد أقصى، واللوجو لازم يبقى علامة مش بانر.
  static const double _logoWidth = 158;

  /// أطول من حركة اللوجو (٩٠٠) عشان المحتوى يخلص بعد ما اللوجو يستقر.
  static const Duration _total = Duration(milliseconds: 1150);
  static const int _logoMs = 900;

  late final AnimationController _c =
      AnimationController(vsync: this, duration: _total);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// ظهور مع صعود بسيط في نافذة زمنية محددة. لو الحركة مقلّلة بيرجّع الطفل
  /// زي ما هو (آخر حالة).
  Widget _staged({
    required double begin,
    required double end,
    required Widget child,
  }) {
    if (!_started || _c.value >= 1 || MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    final a = CurvedAnimation(
      parent: _c,
      curve: Interval(begin, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.10),
          end: Offset.zero,
        ).animate(a),
        child: child,
      ),
    );
  }

  Widget _point(WhatsNewPoint point, AppText text, double begin) {
    return _staged(
      begin: begin,
      end: begin + 0.22,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(bottom: AppSpace.s10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // نقطة نحاسية صغيرة بدل أيقونة: أقرب لعلامة في وثيقة منها
            // لزخرفة، وبتفضل مقروءة عند تكبير الخط.
            Padding(
              padding: const EdgeInsetsDirectional.only(top: AppSpace.s9),
              child: Container(
                width: AppSpace.s5,
                height: AppSpace.s5,
                decoration: const BoxDecoration(
                  color: AppColors.brass,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s10),
            Expanded(
              child: Text(
                point.text(widget.languageCode),
                style: text.body.copyWith(color: AppColors.body),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final release = widget.release;
    final points = release.points;

    return OmranDialog(
      tone: OmranDialogTone.confirm,
      title: release.title(widget.languageCode),
      header: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(bottom: AppSpace.s4),
          child: AuthLockup(width: _logoWidth, durationMs: _logoMs),
        ),
      ),
      message: release.version,
      primaryLabel: release.cta(widget.languageCode),
      onPrimary: () => Navigator.of(context).pop(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < points.length; i++)
            _point(points[i], text, 0.30 + i * 0.13),
        ],
      ),
    );
  }
}
