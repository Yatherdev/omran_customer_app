part of 'request_overview.dart';


// -----------------------------------------------------------------------------
// شيب الحالة
// -----------------------------------------------------------------------------

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: EdgeInsets.symmetric(
        horizontal: _s(context, 2.6, 8, 11),
        vertical: _s(context, 0.7, 2, 4),
      ),
      decoration: BoxDecoration(
        color: _cStrip,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _cLine),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontSize: _s(context, 2.4, 8.5, 10.5),
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: _cOrange,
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

// -----------------------------------------------------------------------------
// كارت الرحلة — ٤ خطوات بخط متصل ونقط
// -----------------------------------------------------------------------------

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({
    required this.step,
    this.onStageTap,
    this.interactiveStages = const <int>{},
    this.subtitleFor,
  });

  /// الخطوة الحالية من ١ لـ٤.
  final int step;

  /// فتح مرحلة من الخطوات — null للخطوات اللي مش مدخل.
  final void Function(int index)? onStageTap;

  /// أرقام الخطوات القابلة للضغط (١ لـ٣ — «استلام الطلب» عرض بس).
  final Set<int> interactiveStages;

  /// سطر فرعي اختياري تحت اسم الخطوة (زي ملاحظة المراجعة).
  final String? Function(int index)? subtitleFor;

  static const List<String> _labels = <String>[
    'استلام الطلب',
    'مراجعة فنية',
    'عرض السعر',
    'تأكيد التنفيذ',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: _s(context, 2.7, 8, 13),
        horizontal: _s(context, 3.4, 10, 15),
      ),
      decoration: BoxDecoration(
        color: _cCream,
        borderRadius: BorderRadius.circular(_s(context, 4, 12, 18)),
        border: Border.all(color: _cCardLine),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _labels.length; i++) ...[
            if (i > 0) SizedBox(height: _s(context, 1.5, 4, 8)),
            _JourneyRow(
              label: _labels[i],
              index: i,
              step: step,
              first: i == 0,
              last: i == _labels.length - 1,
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
    final baseH = _s(context, 7.6, 30, 38);
    // السطر الفرعي (ملاحظة المراجعة) بيزوّد ارتفاع الصف بس لما يكون موجود.
    final rowH = subtitle == null ? baseH : baseH + _s(context, 5.5, 20, 26);
    final dotColW = _s(context, 4, 13, 16);
    final dotSize = current ? _s(context, 3.4, 11, 14) : _s(context, 2.2, 7, 9);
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
                            color: topDone ? _cJourneyDone : _cJourneyTodo,
                          ),
                        if (!last)
                          Container(
                            height: rowH / 2,
                            width: 2,
                            color: bottomDone ? _cJourneyDone : _cJourneyTodo,
                          ),
                      ],
                    ),
                  ),
                Center(child: _dot(dotSize, done, current)),
              ],
            ),
          ),
          SizedBox(width: _s(context, 2.4, 7, 11)),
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
                          fontSize: _s(context, 2.8, 9, 11.5),
                          height: 1.45,
                          fontWeight: current
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: done
                              ? _cNameDone
                              : current
                              ? _cInk
                              : _cNameTodo,
                        ),
                      ),
                      if (subtitle != null) ...[
                        SizedBox(height: _s(context, 0.8, 2, 4)),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: _s(context, 2.4, 8, 10),
                            height: 1.35,
                            fontWeight: FontWeight.w500,
                            color: _cSub,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: _s(context, 2, 6, 10)),
                Expanded(child: Container(height: 1, color: _cSoftLine)),
                SizedBox(width: _s(context, 2, 6, 10)),
                Text(
                  done
                      ? 'تم'
                      : current
                      ? (onTap != null ? 'اضغط هنا' : 'الآن')
                      : 'لم يبدأ',
                  style: TextStyle(
                    fontSize: _s(context, 2.4, 8, 10),
                    height: 1.2,
                    fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                    color: done
                        ? _cSub
                        : current
                        ? _cOrange
                        : _cTodoLabel,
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
          color: _cOrange,
          boxShadow: const <BoxShadow>[
            BoxShadow(color: _cCream, spreadRadius: 3),
            BoxShadow(color: _cLine, spreadRadius: 4.5),
          ],
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? _cBrown : _cCream,
        border: done ? null : Border.all(color: _cDotEmpty, width: 1.7),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// شريط الميزانية المدمج
// -----------------------------------------------------------------------------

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
      height: _s(context, 3.2, 11, 14),
      color: AppColors.border2,
      margin: EdgeInsets.symmetric(horizontal: _s(context, 1.8, 5, 8)),
    );

    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
      padding: EdgeInsets.symmetric(
        vertical: _s(context, 2.4, 7, 10),
        horizontal: _s(context, 3.4, 10, 15),
      ),
      decoration: BoxDecoration(
        color: _cStrip,
        borderRadius: BorderRadius.circular(_s(context, 3, 9, 13)),
        border: Border.all(color: _cLine),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'الميزانية',
            style: TextStyle(
              fontSize: _s(context, 2.7, 9, 11),
              height: 1.2,
              fontWeight: FontWeight.w500,
              color: _cSub,
            ),
          ),
          sep(),
          Flexible(
            child: Text(
              level,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: _s(context, 3.1, 10.5, 13),
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: _cOrange,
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
                  fontSize: _s(context, 2.7, 9, 11),
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  color: _cSub,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// كارت الخانتين — الأوض والصور، كل واحدة بتفتح شيت
// -----------------------------------------------------------------------------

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

    final gap = SizedBox(width: _s(context, 2.4, 7, 11));
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
      padding: EdgeInsets.all(_s(context, 2.6, 8, 12)),
      decoration: BoxDecoration(
        color: _cStrip,
        borderRadius: BorderRadius.circular(_s(context, 4, 12, 18)),
        border: Border.all(color: _cLine),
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
    final radius = BorderRadius.circular(_s(context, 3.4, 10, 14));
    return Material(
      color: _cCream,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: _s(context, 2.7, 8, 12),
            horizontal: _s(context, 1.6, 4, 7),
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: _cCardLine),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: _s(context, 2.4, 8, 10),
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  color: _cSub,
                ),
              ),
              SizedBox(height: _s(context, 1.4, 4, 7)),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: _s(context, 3.9, 12.5, 16),
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: _cInk,
                      ),
                    ),
                  ),
                  SizedBox(width: _s(context, 1.2, 3, 5)),
                  Icon(
                    Icons.chevron_left,
                    size: _s(context, 3, 10, 13),
                    color: _cOrange,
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