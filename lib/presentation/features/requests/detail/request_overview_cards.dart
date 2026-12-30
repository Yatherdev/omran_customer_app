part of 'request_overview.dart';

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.sizes.d(2.6 * Sizes.designWidth / 100).clamp(8, 11),
        vertical: context.sizes.d(0.7 * Sizes.designWidth / 100).clamp(2, 4),
      ),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border2),
      ),
      child: Text(
        label,
        // الحالة بتتعرض كاملة — بتلف لو الطول مش كفاية بدل ما تتقصّ.
        style: AppText.of(context).caption.copyWith(color: AppColors.orange),
      ),
    );
    if (onTap == null) return chip;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: chip,
      ),
    );
  }
}

/// خط الرحلة اللي العميل بيتابعه: نقطة لكل مرحلة، والمرحلة الحالية
/// والملاحظة اللي عليها. الطول بيزيد مع النص — مفيش ارتفاع ثابت يتقصّ.
class JourneyTimeline extends StatelessWidget {
  const JourneyTimeline({
    super.key,
    required this.step,
    this.stepCount = 6,
    this.onStageTap,
    this.interactiveStages = const <int>{},
    this.statusFor,
  });

  /// الخطوة الحالية من ١ لآخر خطوة ظاهرة.
  final int step;

  /// عدد المراحل الظاهرة: ٤ قبل ما العقد يتوقّع، ٦ بعده.
  final int stepCount;

  /// فتح مرحلة من الخطوات — null للخطوات اللي مش مدخل.
  final void Function(int index)? onStageTap;

  /// أرقام الخطوات القابلة للضغط (١ لـ٣ — «استلام الطلب» عرض بس).
  final Set<int> interactiveStages;

  /// سطر فرعي اختياري تحت اسم الخطوة (زي ملاحظة المراجعة).
  /// نص الحالة اللي بيتكتب مكان «تم»/«الآن»/«لم يبدأ» لو المرحلة محتاجة توضيح.
  final String? Function(int index)? statusFor;

  /// ست مراحل بأسمائها. الأربع الأولى بتظهر دايماً، و«الدفع» و«التصنيع
  /// والتسليم» بيظهروا بعد ما العقد يتوقّع.
  static List<String> _labelsFor(AppLocalizations l10n) => <String>[
    l10n.stageOrderReceived,
    l10n.stageTechnicalReview,
    l10n.quote,
    l10n.stageContract,
    l10n.stagePayment,
    l10n.stageProductionDelivery,
  ];

  @override
  Widget build(BuildContext context) {
    final labels = _labelsFor(AppLocalizations.of(context));
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: context.sizes.d(2.7 * Sizes.designWidth / 100).clamp(8, 13),
        horizontal: context.sizes
            .d(3.4 * Sizes.designWidth / 100)
            .clamp(10, 15),
      ),
      decoration: BoxDecoration(
        color: AppColors.paperAlt,
        borderRadius: BorderRadius.circular(
          context.sizes.d(4 * Sizes.designWidth / 100).clamp(12, 18),
        ),
        border: Border.all(color: AppColors.border2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < stepCount; i++) ...[
            if (i > 0)
              SizedBox(
                height: context.sizes
                    .d(1.5 * Sizes.designWidth / 100)
                    .clamp(4, 8),
              ),
            _JourneyRow(
              label: labels[i],
              index: i,
              step: step,
              first: i == 0,
              last: i == stepCount - 1,
              statusOverride: statusFor?.call(i),
              onTap:
                  onStageTap != null &&
                      interactiveStages.contains(i) &&
                      i <= step - 1
                  ? () => onStageTap!(i)
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _JourneyRow extends StatelessWidget {
  const _JourneyRow({
    required this.label,
    required this.index,
    required this.step,
    required this.first,
    required this.last,
    this.statusOverride,
    this.onTap,
  });

  final String label;
  final int index;
  final int step;
  final bool first;
  final bool last;
  final String? statusOverride;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final done = index < step - 1;
    final current = index == step - 1;
    // أقل ارتفاع للصف: نفس ارتفاع الصف القديم، والصف بيكبر لما النص يطول.
    final minH = context.sizes.d(AppSize.journeyRow);
    final dotColW = context.sizes.d(AppSize.journeyDotCol);
    final dotSize = current
        ? context.sizes.d(AppSize.journeyDotCurrent)
        : context.sizes.d(AppSize.journeyDot);

    // لون كل نص خط: اللي فوق النقطة بلون الخطوة اللي قبله، واللي تحتها
    // بلون الخطوة دي — عشان «تم» يخلّي الخط البني يوصل للنقطة الجاية.
    final topDone = index - 1 < step - 1 && index > 0;
    final bottomDone = index < step - 1 && !last;
    final topColor = topDone ? AppColors.primary : AppColors.inputBorder;
    final bottomColor = bottomDone ? AppColors.primary : AppColors.inputBorder;

    final caption = AppText.of(context).caption;
    // نص ارتفاع سطر الكابشن عشان الشرطة الأفقية تفضل في نص أول سطر،
    // مهما كان حجم الخط أو تكبير النص.
    final lineTop =
        MediaQuery.textScalerOf(context).scale(caption.fontSize ?? 12) / 2;

    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minH),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: dotColW,
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      // أول مرحلة مالهاش خط فوقها.
                      child: first
                          ? const SizedBox.shrink()
                          : Container(width: 2, color: topColor),
                    ),
                  ),
                  SizedBox(
                    width: dotSize,
                    height: dotSize,
                    child: Center(child: _dot(dotSize, done, current)),
                  ),
                  Expanded(
                    child: Center(
                      // آخر مرحلة مالهاش خط تحتها.
                      child: last
                          ? const SizedBox.shrink()
                          : Container(width: 2, color: bottomColor),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s8),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          // مفيش قص: الاسم بيلف لو الطول مش كفاية.
                          style: caption.copyWith(
                            color: done
                                ? AppColors.ink2
                                : current
                                ? AppColors.ink
                                : AppColors.ink3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.s8),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: lineTop),
                      child: Container(height: 1, color: AppColors.inputBorder),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s8),
                  // خانة الحالة بعرض ثابت، فكل الشرطات بتخلص عند نفس الخط.
                  SizedBox(
                    width: AppSize.journeyStatus,
                    child: Text(
                      // الحالة الغالبة (زي «محتاج توضيح») بتتكتب هنا مكان «تم».
                      statusOverride ??
                          (done
                              ? AppLocalizations.of(context).done
                              : current
                              ? (onTap != null
                                    ? AppLocalizations.of(context).tapHere
                                    : AppLocalizations.of(context).stageNow)
                              : AppLocalizations.of(context).stageNotStarted),
                      textAlign: TextAlign.end,
                      style: caption.copyWith(
                        color: done
                            ? AppColors.ink2
                            : current
                            ? AppColors.orange
                            : AppColors.ink3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(onTap: onTap, child: row),
    );
  }

  Widget _dot(double size, bool done, bool current) {
    if (current) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.orange,
          boxShadow: const <BoxShadow>[
            BoxShadow(color: AppColors.paperAlt, spreadRadius: 3),
            BoxShadow(color: AppColors.border2, spreadRadius: 4.5),
          ],
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppColors.primary : AppColors.paperAlt,
        border: done ? null : Border.all(color: AppColors.border2, width: 1.7),
      ),
    );
  }
}

/// شيب أحمر «ملغي» / «مرفوض» فوق خطوات الرحلة للطلبات المنتهية.
class _TerminalChip extends StatelessWidget {
  const _TerminalChip({required this.cancelled});

  final bool cancelled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.sizes.d(3 * Sizes.designWidth / 100).clamp(10, 14),
        vertical: context.sizes.d(1 * Sizes.designWidth / 100).clamp(3, 6),
      ),
      decoration: BoxDecoration(
        color: AppColors.dangerBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.dangerBorder),
      ),
      child: Text(
        cancelled
            ? AppLocalizations.of(context).cancelled
            : AppLocalizations.of(context).statusRejected,
        style: AppText.of(context).caption.copyWith(color: AppColors.danger),
      ),
    );
  }
}

class _BudgetStrip extends StatelessWidget {
  const _BudgetStrip({this.band, this.range});

  final String? band;
  final String? range;

  @override
  Widget build(BuildContext context) {
    final level = band ?? range;
    final sub = band != null ? range : null;
    if (level == null) return const SizedBox.shrink();

    Widget sep() => Container(
      width: 1,
      height: context.sizes.d(3.2 * Sizes.designWidth / 100).clamp(11, 14),
      color: AppColors.border2,
      margin: EdgeInsets.symmetric(
        horizontal: context.sizes.d(1.8 * Sizes.designWidth / 100).clamp(5, 8),
      ),
    );

    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
      padding: EdgeInsets.symmetric(
        vertical: context.sizes.d(2.4 * Sizes.designWidth / 100).clamp(7, 10),
        horizontal: context.sizes
            .d(3.4 * Sizes.designWidth / 100)
            .clamp(10, 15),
      ),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(
          context.sizes.d(3 * Sizes.designWidth / 100).clamp(9, 13),
        ),
        border: Border.all(color: AppColors.border2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            AppLocalizations.of(context).budget,
            style: AppText.of(context).caption.copyWith(color: AppColors.ink2),
          ),
          sep(),
          Flexible(
            child: Text(
              level,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.of(
                context,
              ).caption.copyWith(color: AppColors.orange),
            ),
          ),
          if (sub != null) ...[
            sep(),
            Flexible(
              child: Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.of(
                  context,
                ).caption.copyWith(color: AppColors.ink2),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CellsCard extends StatelessWidget {
  const _CellsCard({
    required this.rooms,
    required this.singleRoomValue,
    required this.photoCount,
    required this.onRooms,
    required this.onPhotos,
  });

  final List<Map<String, dynamic>> rooms;

  /// اسم أوضة الطلب المفرد — بيتعرض كنص في خانة «الأوض».
  final String singleRoomValue;
  final int photoCount;
  final VoidCallback onRooms;
  final VoidCallback onPhotos;

  @override
  Widget build(BuildContext context) {
    // الأوضة الواحدة بتتعرض باسمها مش برقم. rooms.isEmpty كانت بتتحسب
    // أوضة واحدة، وكانت بتعرض «١» بدل الاسم.
    final isSingle = rooms.length <= 1;
    final showPhotos = photoCount > 0;
    final f = AppFormats.of(AppLocalizations.of(context).localeName);

    const gap = SizedBox(width: AppSpace.s8);
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
      padding: const EdgeInsets.all(AppSpace.s8),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border2),
      ),
      child: Row(
        children: [
          // «الأوض» بتظهر دايماً: اسم الأوضة في المفرد، والعدد في الكامل.
          Expanded(
            child: _Cell(
              label: AppLocalizations.of(context).rooms,
              value: isSingle ? singleRoomValue : f.digits(rooms.length),
              onTap: onRooms,
            ),
          ),
          if (showPhotos) ...[
            gap,
            Expanded(
              child: _Cell(
                label: AppLocalizations.of(context).photos,
                value: f.digits(photoCount),
                onTap: onPhotos,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.tile);
    return Material(
      color: AppColors.paperAlt,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpace.s10,
            horizontal: AppSpace.s6,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: AppColors.border2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.of(
                  context,
                ).caption.copyWith(color: AppColors.ink2),
              ),
              const SizedBox(height: AppSpace.s4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.of(context).body.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s4),
                  const Icon(
                    Icons.chevron_right,
                    size: AppIconSize.sm,
                    color: AppColors.orange,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
