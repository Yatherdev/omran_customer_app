part of 'sent_screen.dart';

/// تذكرة «استلمنا طلبك»: بطاقة الطلب + الشارة + الفاصل المقطوع.
/// منفصلة عن الشاشة عشان الشاشة تفضل هي الـstate والـload بس.
class _SentTicket extends ConsumerWidget {
  const _SentTicket({
    required this.orderNumber,
    required this.section,
    required this.createdAt,
    required this.sharing,
    required this.requestId,
    required this.onSharePdf,
  });

  final String? orderNumber;
  final String section;
  final String createdAt;
  final bool sharing;
  final String requestId;
  final VoidCallback onSharePdf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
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
                  padding: const EdgeInsetsDirectional.fromSTEB(24, 58, 24, 0),
                  child: Column(
                    children: [
                      Text(
                        l10n.orderNumber,
                        style: AppText.of(context).caption.copyWith(color: AppColors.textMuted),
                      ),
                      const SizedBox(height: AppSpace.s8),
                      if (orderNumber != null)
                        Directionality(
                          textDirection: ui.TextDirection.ltr,
                          child: Text(
                            ltrIsolate(orderNumber!),
                            style: AppText.of(context).pageTitle.copyWith(color: AppColors.brandWalnutDeep),
                          ),
                        )
                      else
                        Text(
                          l10n.orderNumberWillArrive,
                          style: AppText.of(context).cardTitle.copyWith(color: AppColors.brandWalnutDeep),
                        ),
                    ],
                  ),
                ),
                // الفاصل المقطوع الأول.
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpace.s28),
                  child: _TicketCut(),
                ),
                // صف البيانات: نوع الطلب + الوقت.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _dataCell(context, l10n.requestType, section)),
                      // صف الوقت بيختفي لو مفيش وقت مسجل: ممنوع خانة فاضية.
                      if (createdAt.isNotEmpty) ...[
                        const SizedBox(width: AppSpace.s16),
                        Expanded(child: _dataCell(context, l10n.time, createdAt)),
                      ],
                    ],
                  ),
                ),
                // الفاصل المقطوع التاني.
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpace.s28),
                  child: _TicketCut(),
                ),
                // اللي جاي.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.whatsNext,
                        style: AppText.of(context).body.copyWith(color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 17),
                      _nextStep(
                        context,
                        l10n.technicalReview,
                        ops.expectedResponseHours == null
                            ? null
                            : l10n.withinText(
                                  workHoursPhraseFor(
                                      AppFormats.of(AppLocalizations.of(context)
                                          .localeName),
                                      ops.expectedResponseHours!),
                                ),
                      ),
                      const SizedBox(height: 17),
                      // ممنوع وعد برقم ثابت: المدة بتتحدد وقت إرسال العرض، ومكتوبة
                      // في رأس العرض نفسه.
                      _nextStep(
                        context,
                        l10n.priceOffer,
                        l10n.offerAfterReview,
                      ),
                    ],
                  ),
                ),
                // الزرار.
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(24, 28, 24, 10),
                  child: _sentButton(context),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 24),
                  child: AppButtonSecondary(
                    label: l10n.shareRequestPdf,
                    onPressed: sharing ? null : onSharePdf,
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

  Widget _dataCell(BuildContext context, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppText.of(context).caption.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpace.s6),
        Text(
          value,
          style: AppText.of(context).body.copyWith(color: AppColors.textPrimary),
        ),
      ],
    );
  }

  Widget _nextStep(BuildContext context, String title, String? detail) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 18,
          height: 18,
          margin: const EdgeInsets.only(top: AppSpace.s1),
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
        const SizedBox(width: AppSpace.s11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppText.of(context).body.copyWith(color: AppColors.textPrimary),
              ),
              // التفصيل بيتخفي لو المدة مش متظبطة في app_config.
              if (detail != null) ...[
                const SizedBox(height: AppSpace.s2),
                Text(
                  detail,
                  style: AppText.of(context).caption.copyWith(color: AppColors.textMuted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _sentButton(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.control);
    return Material(
      color: AppColors.brandWalnut,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => context.push('/request/$requestId'),
        child: SizedBox(
          height: 54,
          child: Center(
            child: Text(
              AppLocalizations.of(context).trackRequest,
              style: AppText.of(context).cardTitle.copyWith(color: AppColors.onBrand),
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
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Text(
          l10n.requestReceived,
          textAlign: TextAlign.center,
          style: AppText.of(context).pageTitle.copyWith(color: AppColors.textPrimary),
        ),
        const SizedBox(height: AppSpace.s10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 290),
          child: Text(
            l10n.requestReviewDetails,
            textAlign: TextAlign.center,
            style: AppText.of(context).caption.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
