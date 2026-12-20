// استلمنا طلبك (الإيصال)
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/config_numbers.dart';
import '../../../core/formatters.dart';
import '../../../data/ops_config.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/request_repository.dart';
import 'order_share.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';

class SentScreen extends ConsumerStatefulWidget {
  const SentScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<SentScreen> createState() => _SentScreenState();
}

class _SentScreenState extends ConsumerState<SentScreen> {
  Map<String, dynamic>? _request;
  bool _loading = true;
  bool _sharing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final request = await ref
          .read(requestRepositoryProvider)
          .fetchRequest(widget.requestId);
      if (!mounted) return;
      setState(() {
        _request = request;
        _loading = false;
      });
    } catch (e) {
      logError('sent_screen._load', e);
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل رقم طلبك، جرّب تاني.';
        });
      }
    }
  }

  /// ورقة الطلب PDF: بتتبني على الجهاز وبتتفتح في شيت المشاركة بتاع
  /// الموبايل نفسه.
  Future<void> _sharePdf() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      await shareOrderPdf(
        repo: ref.read(requestRepositoryProvider),
        catalog: ref.read(catalogRepositoryProvider),
        requestId: widget.requestId,
      );
    } catch (e) {
      logError('sent_screen._sharePdf', e);
      if (mounted) showOmranToast(context, 'مش قادرين نجهّز الورقة، جرّب تاني.');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  /// رقم الطلب الرسمي (OM-XXXXXX) — نفس المرجع على كل شاشات العميل.
  /// مفيش رقم مخترع من الـuuid: الطلب بقى بياخد رقمه من الداتا بيز وقت
  /// الإنشاء، ولو لسه ما وصلش بنقول للعميل إنه هيوصله في رسالة.
  String? get _orderNumber {
    final orderNumber = (_request?['order_number'] as String?)?.trim();
    return (orderNumber == null || orderNumber.isEmpty) ? null : orderNumber;
  }

  String get _section {
    final raw = _request?['categories'];
    final c = raw is Map ? Map<String, dynamic>.from(raw) : null;
    return (c?['name_ar'] as String?) ?? '';
  }

  String get _createdAt {
    final raw = _request?['submitted_at'] as String?;
    final parsed = raw == null ? null : DateTime.tryParse(raw);
    if (parsed == null) return '';
    return toArabicDigits(DateFormat('d MMMM y', 'ar').format(parsed));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        context.go('/home');
      },
      child: Scaffold(
        backgroundColor: AppColors.surfaceCanvasDeep,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: _loading
                      ? const AppSkeletonList(rows: 3)
                      : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: OmranBanner(
                              message: _error!,
                              tone: OmranBannerTone.danger,
                              iconPaths: OmranIcons.alert,
                            ),
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 26,
                              ),
                              child: const _Header(),
                            ),
                            const SizedBox(height: 76),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 26,
                              ),
                              child: Center(child: _ticket()),
                            ),
                          ],
                        ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _ticket() {
    // المواعيد اللي بتظهر للعميل من app_config. القيمة الفاضية = السطر يتخفي.
    final ops = ref.watch(opsConfigProvider).valueOrNull ?? OpsConfig.empty;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.ticketShadowLarge,
                  offset: Offset(0, 26),
                  blurRadius: 48,
                  spreadRadius: -26,
                ),
                BoxShadow(
                  color: AppColors.ticketShadowSmall,
                  offset: Offset(0, 2),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // رقم الطلب.
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 58, 24, 0),
                  child: Column(
                    children: [
                      Text(
                        'رقم الطلب',
                        style: TextStyle(
                          fontSize: context.sizes.f(11.5),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_orderNumber != null)
                        Directionality(
                          textDirection: ui.TextDirection.ltr,
                          child: Text(
                            ltrIsolate(_orderNumber!),
                            style: TextStyle(
                              fontSize: context.sizes.f(25),
                              fontWeight: FontWeight.w500,
                              letterSpacing: 2.6,
                              color: AppColors.brandWalnutDeep,
                            ),
                          ),
                        )
                      else
                        Text(
                          'رقمك هيوصلك في رسالة',
                          style: TextStyle(
                            fontSize: context.sizes.f(16),
                            fontWeight: FontWeight.w500,
                            color: AppColors.brandWalnutDeep,
                          ),
                        ),
                    ],
                  ),
                ),
                // الفاصل المقطوع الأول.
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: _TicketCut(),
                ),
                // صف البيانات: نوع الطلب + الوقت.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _dataCell('نوع الطلب', _section)),
                      // صف الوقت بيختفي لو مفيش وقت مسجل: ممنوع خانة فاضية.
                      if (_createdAt.isNotEmpty) ...[
                        const SizedBox(width: 16),
                        Expanded(child: _dataCell('الوقت', _createdAt)),
                      ],
                    ],
                  ),
                ),
                // الفاصل المقطوع التاني.
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: _TicketCut(),
                ),
                // اللي جاي.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'اللي جاي',
                        style: TextStyle(
                          fontSize: context.sizes.f(13.5),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 17),
                      _nextStep(
                        'مراجعة فنية للتصميم والمقاسات',
                        ops.expectedResponseHours == null
                            ? null
                            : 'خلال '
                                  '${workHoursPhrase(ops.expectedResponseHours!)}',
                      ),
                      const SizedBox(height: 17),
                      // ممنوع وعد برقم ثابت: المدة بتتحدد وقت إرسال العرض، ومكتوبة
                      // في رأس العرض نفسه.
                      _nextStep(
                        'عرض السعر',
                        'بعد المراجعة، ومكتوب فيه تاريخ انتهاء صلاحيته',
                      ),
                    ],
                  ),
                ),
                // الزرار.
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 10),
                  child: _sentButton(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: AppButtonSecondary(
                    label: 'شارك طلبك PDF',
                    onPressed: _sharing ? null : _sharePdf,
                  ),
                ),
              ],
            ),
          ),
          // الشارة.
          Positioned(
            top: -38,
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.brandWalnut,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.surfaceCanvasDeep,
                    spreadRadius: 7,
                  ),
                  const BoxShadow(
                    color: AppColors.sentBadgeShadow,
                    offset: Offset(0, 14),
                    blurRadius: 24,
                    spreadRadius: -12,
                  ),
                ],
              ),
              child: AppIcon(
                OmranIcons.check,
                size: 30,
                color: AppColors.onBrand,
                strokeWidth: 1.8,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dataCell(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: context.sizes.f(11.5),
            fontWeight: FontWeight.w400,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontSize: context.sizes.f(14),
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _nextStep(String title, String? detail) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 18,
          height: 18,
          margin: const EdgeInsets.only(top: 1),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.brandWalnut.withValues(alpha: 0.35),
            ),
          ),
          child: Center(
            child: AppIcon(
              OmranIcons.check,
              size: 9,
              color: AppColors.brandWalnut,
              strokeWidth: 1.3,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: context.sizes.f(13),
                  fontWeight: FontWeight.w500,
                  height: 1.55,
                  color: AppColors.textPrimary,
                ),
              ),
              // التفصيل بيتخفي لو المدة مش متظبطة في app_config.
              if (detail != null) ...[
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: context.sizes.f(12),
                    fontWeight: FontWeight.w300,
                    height: 1.6,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _sentButton() {
    final radius = BorderRadius.circular(14);
    return Material(
      color: AppColors.brandWalnut,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => context.push('/request/${widget.requestId}'),
        child: SizedBox(
          height: 54,
          child: Center(
            child: Text(
              'تابع طلبك',
              style: TextStyle(
                fontSize: context.sizes.f(15),
                fontWeight: FontWeight.w500,
                color: AppColors.onBrand,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// الفاصل المقطوع بتاع التذكرة: خط متقطع + دايرة في كل طرف.
class _TicketCut extends StatelessWidget {
  const _TicketCut();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _DashedLinePainter(color: AppColors.borderDashed),
            ),
          ),
          PositionedDirectional(start: -8, top: -8, child: _cutCircle()),
          PositionedDirectional(end: -8, top: -8, child: _cutCircle()),
        ],
      ),
    );
  }

  Widget _cutCircle() {
    return Container(
      width: 16,
      height: 16,
      decoration: const BoxDecoration(
        color: AppColors.surfaceCanvasDeep,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({required this.color});

  final Color color;

  static const double _dash = 4;
  static const double _gap = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final y = size.height / 2;
    var x = 0.0;
    while (x < size.width) {
      final end = (x + _dash).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
      x += _dash + _gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'استلمنا طلبك',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: context.sizes.f(27),
            fontWeight: FontWeight.w300,
            height: 1.4,
            letterSpacing: 0,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 290),
          child: Text(
            'هنراجع التصميم والمقاسات والخامات، ونتواصل معاك لو محتاجين أي تفاصيل قبل عرض السعر.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.sizes.f(12.5),
              fontWeight: FontWeight.w300,
              height: 1.95,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
