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
        maxLines: 1,
        style: TextStyle(
          fontSize: context.sizes.f(2.4 * Sizes.designWidth / 100).clamp(8.5, 10.5),
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: AppColors.orange,
        ),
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


class _JourneyCard extends StatelessWidget {
  const _JourneyCard({
    required this.step,
    this.stepCount = 6,
    this.onStageTap,
    this.interactiveStages = const <int>{},
    this.subtitleFor,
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
  final String? Function(int index)? subtitleFor;

  /// ست مراحل بأسمائها. الأربع الأولى بتظهر دايماً، و«الدفع» و«التصنيع
  /// والتسليم» بيظهروا بعد ما العقد يتوقّع.
  static const List<String> _labels = <String>[
    'استلام الطلب',
    'مراجعة فنية',
    'عرض السعر',
    'العقد',
    'الدفع',
    'التصنيع والتسليم',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: context.sizes.d(2.7 * Sizes.designWidth / 100).clamp(8, 13),
        horizontal: context.sizes.d(3.4 * Sizes.designWidth / 100).clamp(10, 15),
      ),
      decoration: BoxDecoration(
        color: AppColors.paperAlt,
        borderRadius: BorderRadius.circular(context.sizes.d(4 * Sizes.designWidth / 100).clamp(12, 18)),
        border: Border.all(color: AppColors.border2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < stepCount; i++) ...[
            if (i > 0) SizedBox(height: context.sizes.d(1.5 * Sizes.designWidth / 100).clamp(4, 8)),
            _JourneyRow(
              label: _labels[i],
              index: i,
              step: step,
              first: i == 0,
              last: i == stepCount - 1,
              subtitle: subtitleFor?.call(i),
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
    this.subtitle,
    this.onTap,
  });

  final String label;
  final int index;
  final int step;
  final bool first;
  final bool last;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final done = index < step - 1;
    final current = index == step - 1;
    final baseH = context.sizes.d(7.6 * Sizes.designWidth / 100).clamp(30, 38).toDouble();
    // السطر الفرعي (ملاحظة المراجعة) بيزوّد ارتفاع الصف بس لما يكون موجود.
    final rowH = subtitle == null ? baseH : baseH + context.sizes.d(5.5 * Sizes.designWidth / 100).clamp(20, 26);
    final dotColW = context.sizes.d(4 * Sizes.designWidth / 100).clamp(13, 16).toDouble();
    final dotSize = current ? context.sizes.d(3.4 * Sizes.designWidth / 100).clamp(11, 14).toDouble() : context.sizes.d(2.2 * Sizes.designWidth / 100).clamp(7, 9).toDouble();
    final centerY = rowH / 2;

    // لون كل نص خط: اللي فوق النقطة بلون الخطوة اللي قبله، واللي تحتها
    // بلون الخطوة دي — عشان «تم» يخلّي الخط البني يوصل للنقطة الجاية.
    final topDone = index - 1 < step - 1 && index > 0;
    final bottomDone = index < step - 1 && !last;

    final row = SizedBox(
      height: rowH,
      child: Row(
        children: [
          SizedBox(
            width: dotColW,
            child: Stack(
              children: [
                // الخط الرأسي ورا النقطة — بيكمّل من حافة الصف للتانية.
                if (!first || !last)
                  PositionedDirectional(
                    start: 0,
                    end: 0,
                    top: first ? centerY : 0,
                    bottom: last ? centerY : 0,
                    child: Column(
                      children: [
                        if (!first)
                          Container(
                            height: rowH / 2,
                            width: 2,
                            color: topDone ? AppColors.primary : AppColors.border2,
                          ),
                        if (!last)
                          Container(
                            height: rowH / 2,
                            width: 2,
                            color: bottomDone ? AppColors.primary : AppColors.border2,
                          ),
                      ],
                    ),
                  ),
                Center(child: _dot(dotSize, done, current)),
              ],
            ),
          ),
          SizedBox(width: context.sizes.d(2.4 * Sizes.designWidth / 100).clamp(7, 11)),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: context.sizes.f(2.8 * Sizes.designWidth / 100).clamp(9, 11.5),
                          height: 1.45,
                          fontWeight: current
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: done
                              ? AppColors.ink2
                              : current
                              ? AppColors.ink
                              : AppColors.ink3,
                        ),
                      ),
                      if (subtitle != null) ...[
                        SizedBox(height: context.sizes.d(0.8 * Sizes.designWidth / 100).clamp(2, 4)),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: context.sizes.f(2.4 * Sizes.designWidth / 100).clamp(8, 10),
                            height: 1.35,
                            fontWeight: FontWeight.w500,
                            color: AppColors.ink2,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: context.sizes.d(2 * Sizes.designWidth / 100).clamp(6, 10)),
                Expanded(child: Container(height: 1, color: AppColors.divider)),
                SizedBox(width: context.sizes.d(2 * Sizes.designWidth / 100).clamp(6, 10)),
                Text(
                  done
                      ? 'تم'
                      : current
                      ? (onTap != null ? 'اضغط هنا' : 'الآن')
                      : 'لم يبدأ',
                  style: TextStyle(
                    fontSize: context.sizes.f(2.4 * Sizes.designWidth / 100).clamp(8, 10),
                    height: 1.2,
                    fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                    color: done
                        ? AppColors.ink2
                        : current
                        ? AppColors.orange
                        : AppColors.ink3,
                  ),
                ),
              ],
            ),
          ),
        ],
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
        cancelled ? 'ملغي' : 'مرفوض',
        style: TextStyle(
          fontSize: context.sizes.f(2.6 * Sizes.designWidth / 100).clamp(9, 11),
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: AppColors.danger,
        ),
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
      margin: EdgeInsets.symmetric(horizontal: context.sizes.d(1.8 * Sizes.designWidth / 100).clamp(5, 8)),
    );

    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
      padding: EdgeInsets.symmetric(
        vertical: context.sizes.d(2.4 * Sizes.designWidth / 100).clamp(7, 10),
        horizontal: context.sizes.d(3.4 * Sizes.designWidth / 100).clamp(10, 15),
      ),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(context.sizes.d(3 * Sizes.designWidth / 100).clamp(9, 13)),
        border: Border.all(color: AppColors.border2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'الميزانية',
            style: TextStyle(
              fontSize: context.sizes.f(2.7 * Sizes.designWidth / 100).clamp(9, 11),
              height: 1.2,
              fontWeight: FontWeight.w500,
              color: AppColors.ink2,
            ),
          ),
          sep(),
          Flexible(
            child: Text(
              level,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: context.sizes.f(3.1 * Sizes.designWidth / 100).clamp(10.5, 13),
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: AppColors.orange,
              ),
            ),
          ),
          if (sub != null) ...[
            sep(),
            Flexible(
              child: Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: context.sizes.f(2.7 * Sizes.designWidth / 100).clamp(9, 11),
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink2,
                ),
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
    // المفرد = أوضة واحدة (صف أوضة واحد). rooms.isEmpty كانت بتتحسب مفرد،
    // وبعد ما المفرد بقى له صف أوضة بقى بيتعامل كأنه فرش كامل ويعرض «١»
    // بدل اسم الأوضة.
    final isSingle = rooms.length <= 1;
    final showPhotos = photoCount > 0;

    final gap = SizedBox(width: context.sizes.d(2.4 * Sizes.designWidth / 100).clamp(7, 11));
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
      padding: EdgeInsets.all(context.sizes.d(2.6 * Sizes.designWidth / 100).clamp(8, 12)),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(context.sizes.d(4 * Sizes.designWidth / 100).clamp(12, 18)),
        border: Border.all(color: AppColors.border2),
      ),
      child: Row(
        children: [
          // «الأوض» بتظهر دايماً: اسم الأوضة في المفرد، والعدد في الكامل.
          Expanded(
            child: _Cell(
              label: 'الأوض',
              value: isSingle ? singleRoomValue : arDigits(rooms.length),
              onTap: onRooms,
            ),
          ),
          if (showPhotos) ...[
            gap,
            Expanded(
              child: _Cell(
                label: 'الصور',
                value: arDigits(photoCount),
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
    final radius = BorderRadius.circular(context.sizes.d(3.4 * Sizes.designWidth / 100).clamp(10, 14));
    return Material(
      color: AppColors.paperAlt,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: context.sizes.d(2.7 * Sizes.designWidth / 100).clamp(8, 12),
            horizontal: context.sizes.d(1.6 * Sizes.designWidth / 100).clamp(4, 7),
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
                style: TextStyle(
                  fontSize: context.sizes.f(2.4 * Sizes.designWidth / 100).clamp(8, 10),
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink2,
                ),
              ),
              SizedBox(height: context.sizes.d(1.4 * Sizes.designWidth / 100).clamp(4, 7)),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: context.sizes.f(3.9 * Sizes.designWidth / 100).clamp(12.5, 16),
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  SizedBox(width: context.sizes.d(1.2 * Sizes.designWidth / 100).clamp(3, 5)),
                  Icon(
                    Icons.chevron_right,
                    size: context.sizes.d(3 * Sizes.designWidth / 100).clamp(10, 13),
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