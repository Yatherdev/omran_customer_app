// شاشة «الجديد في النسخة»: أول حاجة العميل بيشوفها بعد السبراش، مرة واحدة
// لكل نسخة.
//
// التركيب: لوجو السبراش كبير فوق كبطل، ورقم النسخة تحته هادي كبيانات مش
// عنوان، وبعده العنوان، وبعده كارت واحد شايل السطور — عشان الشاشة يبقى
// ليها شكل مش نص طاير. الزرار تحت، بعرض الشاشة، وبره منطقة الآيفون.
//
// الحركة: اللوجو بيوصل الأول ويستقر، وبعده العنوان، وبعده السطور واحدة
// ورا التانية، والزرار آخر حاجة. كله بيبطّأ ويقف، مفيش ارتداد ولا تكرار.
// مع تقليل الحركة الشاشة بتوصل على آخر فريم على طول.

import 'package:flutter/material.dart';

import '../../../core/store_link.dart';
import '../../../core/theme/theme.dart';
import '../../../core/whats_new.dart';
import '../../../l10n/app_localizations.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/glass_kit.dart';
import '../auth/widgets/auth_display.dart';

/// بتفتح الشاشة وترجّع لما تتقفل.
Future<void> showWhatsNewScreen(
  BuildContext context, {
  required WhatsNewRelease release,
  required String languageCode,
}) {
  // مقاس الخط وقرار الحركة بيتاخدوا من الشاشة اللي فتحتها، مش من الراوتر.
  final media = MediaQuery.of(context);
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => MediaQuery(
        data: media,
        child: WhatsNewScreen(release: release, languageCode: languageCode),
      ),
      transitionsBuilder: (_, animation, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        child: child,
      ),
    ),
  );
}

class WhatsNewScreen extends StatefulWidget {
  const WhatsNewScreen({
    super.key,
    required this.release,
    required this.languageCode,
  });

  final WhatsNewRelease release;
  final String languageCode;

  @override
  State<WhatsNewScreen> createState() => _WhatsNewScreenState();
}

class _WhatsNewScreenState extends State<WhatsNewScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _total = Duration(milliseconds: 1400);
  static const int _logoMs = 1000;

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

  bool get _still => _started &&
      _c.value < 1 &&
      !MediaQuery.disableAnimationsOf(context);

  /// ظهور مع صعود ١٢ بكسل، في نافذة زمنية محددة، بتباطؤ وبدون ارتداد.
  Widget _staged({
    required double begin,
    required double end,
    required Widget child,
  }) {
    if (!_still) return child;
    final a = CurvedAnimation(
      parent: _c,
      curve: Interval(begin, end.clamp(begin + 0.01, 1.0),
          curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(a),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final l10n = AppLocalizations.of(context);
    final release = widget.release;
    final width = MediaQuery.sizeOf(context).width;
    // اللوجو بطل الشاشة: نص العرض على التليفون، وبسقف على التابلت.
    final logoWidth = (width * 0.52).clamp(150.0, 230.0);
    const side = AppSpace.s24;

    return Scaffold(
      backgroundColor: AppColors.glassPageTop,
      body: GlassPage(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // المحتوى بيتوسّط في المساحة الفاضية لما يبقى أقصر من الشاشة،
              // وبيسكرول لما يبقى أطول منها (خط مكبّر على ٣٢٠).
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                        side, AppSpace.s24, side, AppSpace.s16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                          minHeight: box.maxHeight - AppSpace.s40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      _staged(
                        begin: 0,
                        end: 0.30,
                        child: Center(
                          child: AuthLockup(
                              width: logoWidth, durationMs: _logoMs),
                        ),
                      ),
                      const SizedBox(height: AppSpace.s18),
                      // رقم النسخة بيانات، مش عنوان.
                      _staged(
                        begin: 0.14,
                        end: 0.32,
                        child: Text(
                          release.version,
                          textAlign: TextAlign.center,
                          style: text.caption.copyWith(
                            color: AppColors.faint,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpace.s28),
                      _staged(
                        begin: 0.20,
                        end: 0.42,
                        child: Text(
                          release.title(widget.languageCode),
                          textAlign: TextAlign.center,
                          style: text.pageTitle
                              .copyWith(color: AppColors.heading),
                        ),
                      ),
                      const SizedBox(height: AppSpace.s24),
                      _card(text, release),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // الزرار تحت، ثابت، ومش بيسكرول مع المحتوى.
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                      side, AppSpace.s8, side, AppSpace.s12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _staged(
                        begin: 0.70,
                        end: 0.88,
                        child: AppButton(
                          label: l10n.sysUpdateButton,
                          icon: Icons.download_outlined,
                          onPressed: () => openStoreListing(context),
                        ),
                      ),
                      const SizedBox(height: AppSpace.s4),
                      _staged(
                        begin: 0.78,
                        end: 0.96,
                        child: _Dismiss(
                          label: release.cta(widget.languageCode),
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// كارت واحد شايل السطور: الشاشة بتاخد شكل، والنص مش طاير على الخلفية.
  Widget _card(AppText text, WhatsNewRelease release) {
    final points = release.points;
    return _staged(
      begin: 0.26,
      end: 0.44,
      child: GlassCard(
        padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpace.s20, vertical: AppSpace.s18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < points.length; i++)
              _staged(
                begin: 0.32 + i * 0.10,
                end: 0.56 + i * 0.10,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                      bottom: i == points.length - 1 ? 0 : AppSpace.s16),
                  child: Text(
                    points[i].text(widget.languageCode),
                    style: text.body.copyWith(
                      color: AppColors.body,
                      height: 1.7,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// إغلاق هادي: مش زرار تاني بنفس وزن التحديث، ومكانه ٤٤ عشان يتضغط.
class _Dismiss extends StatelessWidget {
  const _Dismiss({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSize.button,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.button),
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: AppText.of(context)
                .label
                .copyWith(color: AppColors.muted),
          ),
        ),
      ),
    );
  }
}
