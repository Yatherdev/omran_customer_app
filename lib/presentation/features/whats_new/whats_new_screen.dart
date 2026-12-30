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
  final ScrollController _scroll = ScrollController();
  bool _started = false;

  /// فيه محتوى تحت لسه مستخبي؟ لو أيوة، الحرف اللي تحت بيتلاشى بدل ما
  /// يتقطع ورا الفوتر — القطع من غير إشارة بيبان عيب رندر مش سكرول.
  bool _more = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_updateMore);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateMore());
  }

  void _updateMore() {
    if (!_scroll.hasClients || !mounted) return;
    final pos = _scroll.position;
    final more = pos.maxScrollExtent - pos.pixels > 1;
    if (more != _more) setState(() => _more = more);
  }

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
    _scroll.dispose();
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
    // ١٨ أقل من النسبة: على ٣٢٠ بيدي ٨ بكسل ارتفاع أقل، عشان الكارت
    // يقفل بحدّه فوق شريط التلاشي بدل ما يدوب فيه.
    // على ٣٢٠ بضيّق المسافات واللوجو شوية: الإنجليزي بيلف سطور أكتر من
    // العربي، ومن غير كده الكارت بيتعدّى الفوتر ويبان مقطوع.
    final compact = width < 360;
    final logoWidth = compact
        ? (width * 0.44).clamp(120.0, 160.0)
        : ((width * 0.56) - 18).clamp(150.0, 222.0);
    const side = AppSpace.s24;

    return Scaffold(
      backgroundColor: AppColors.glassPageTop,
      body: GlassPage(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // المحتوى من فوق والهوا تحته: الفراغ يبقى مقصود ومقفول بخط
              // الفوتر، مش مساحة سايبها في النص.
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => ShaderMask(
                    // تلاشي آخر ١٢٪ من المساحة لما يبقى فيه باقي تحت.
                    shaderCallback: (rect) {
                      // شريط تلاشي ثابت ٣٢ بكسل، مش نسبة: نسبة كبيرة
                      // بتغسل السطر الأخير كله لما الزيادة تبقى بسيطة.
                      final fade = (32 / rect.height).clamp(0.0, 0.4);
                      return LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: _more
                            ? const <Color>[
                                AppColors.fadeMaskOpaque,
                                AppColors.fadeMaskOpaque,
                                AppColors.fadeMaskClear,
                              ]
                            : const <Color>[
                                AppColors.fadeMaskOpaque,
                                AppColors.fadeMaskOpaque,
                              ],
                        stops: _more ? <double>[0, 1 - fade, 1] : const <double>[0, 1],
                      ).createShader(rect);
                    },
                    blendMode: BlendMode.dstIn,
                    child: SingleChildScrollView(
                    controller: _scroll,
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
                      SizedBox(height: compact ? AppSpace.s12 : AppSpace.s16),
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
                      SizedBox(height: compact ? AppSpace.s18 : AppSpace.s24),
                      _staged(
                        begin: 0.20,
                        end: 0.42,
                        child: Text(
                          release.title(widget.languageCode),
                          textAlign: TextAlign.center,
                          // صندوق سطر ثابت: العربي والإنجليزي بياخدوا نفس
                          // المساحة الرأسية، فالنفس تحت العنوان واحد في اللغتين.
                          strutStyle: StrutStyle(
                            fontSize: text.pageTitle.fontSize!,
                            height: 1.45,
                            forceStrutHeight: true,
                          ),
                          style: text.pageTitle
                              .copyWith(color: AppColors.heading),
                        ),
                      ),
                      SizedBox(height: compact ? AppSpace.s18 : AppSpace.s24),
                      _card(text, release, compact),
                        ],
                      ),
                    ),
                    ),
                  ),
                ),
              ),
              // الزرار تحت، ثابت، ومش بيسكرول مع المحتوى.
              SafeArea(
                top: false,
                child: Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: AppColors.hairline),
                    ),
                  ),
                  padding: const EdgeInsetsDirectional.fromSTEB(
                      side, AppSpace.s12, side, AppSpace.s12),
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
  Widget _card(AppText text, WhatsNewRelease release, bool compact) {
    final points = release.points;
    return _staged(
      begin: 0.26,
      end: 0.44,
      child: GlassCard(
        border: AppColors.hairline,
        padding: EdgeInsetsDirectional.symmetric(
            horizontal: AppSpace.s20,
            vertical: compact ? AppSpace.s14 : AppSpace.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < points.length; i++)
              _staged(
                begin: 0.32 + i * 0.10,
                end: 0.56 + i * 0.10,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                      bottom: i == points.length - 1
                          ? 0
                          : (compact ? AppSpace.s12 : AppSpace.s18)),
                  child: Text(
                    points[i].text(widget.languageCode),
                    style: text.body.copyWith(
                      color: AppColors.body,
                      height: compact ? 1.55 : 1.7,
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
            style: AppText.of(context).label.copyWith(
                  color: AppColors.body,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ),
    );
  }
}
