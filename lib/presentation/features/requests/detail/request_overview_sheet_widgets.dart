part of 'request_overview.dart';



class _SheetHandle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: context.sizes.d(9.4 * Sizes.designWidth / 100).clamp(30, 40),
        height: 4,
        margin: const EdgeInsets.only(top: 10, bottom: 4),
        decoration: BoxDecoration(
          color: AppColors.border2,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: context.sizes.f(4 * Sizes.designWidth / 100).clamp(13.5, 16.5),
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: context.sizes.f(2.4 * Sizes.designWidth / 100).clamp(8.5, 10),
                    height: 1.2,
                    color: AppColors.ink2,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onClose,
            child: Container(
              width: context.sizes.d(8.4 * Sizes.designWidth / 100).clamp(26, 32),
              height: context.sizes.d(8.4 * Sizes.designWidth / 100).clamp(26, 32),
              decoration: const BoxDecoration(
                color: AppColors.paper,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 16, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

/// أيقونة الأوضة من نفس ماب أقسام التطبيق — «house» لأي أوضة ملهاش أيقونة.
String _roomIcon(String name) {
  for (final s in omranSections) {
    if (s.title == name) return s.icon;
  }
  return OmranIcons.house;
}

/// شريط الأوض: بطاقة لكل أوضة — أيقونة فوق والاسم تحتها. المختار غامق
/// بالكامل، واللي بعده بيتلاشى عند الطرف (قناع شفافية مش لون).
class _RoomsStrip extends StatefulWidget {
  const _RoomsStrip({
    required this.rooms,
    required this.selected,
    required this.onSelected,
  });

  final List<String> rooms;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  State<_RoomsStrip> createState() => _RoomsStripState();
}

class _RoomsStripState extends State<_RoomsStrip> {
  static const double _padH = 20;
  static const double _cardWidth = 76;
  static const double _cardHeight = 66;
  static const double _cardGap = 10;
  static const double _cardRadius = 14;
  static const double _iconSize = 20;
  static const int _visibleCards = 4;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final labelSize = (width * 0.0255).clamp(9.0, 10.5);
    // الاتجاه بيتحل هنا لأن shaderCallback مفيهوش Directionality.
    final textDirection = Directionality.of(context);

    final list = ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: _padH),
      itemCount: widget.rooms.length,
      separatorBuilder: (_, __) => const SizedBox(width: _cardGap),
      itemBuilder: (context, i) => _card(cs, i, labelSize),
    );

    return SizedBox(
      height: _cardHeight,
      child: widget.rooms.length > _visibleCards
          ? ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => LinearGradient(
                begin: AlignmentDirectional.centerStart.resolve(textDirection),
                end: AlignmentDirectional.centerEnd.resolve(textDirection),
                colors: const [Colors.white, Colors.white, Colors.transparent],
                stops: const [0.0, 0.86, 1.0],
              ).createShader(rect),
              child: list,
            )
          : list,
    );
  }

  Widget _card(ColorScheme cs, int i, double labelSize) {
    final selected = i == widget.selected;
    final radius = BorderRadius.circular(_cardRadius);
    return SizedBox(
      width: _cardWidth,
      child: Material(
        color: selected ? cs.primary : cs.surface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => widget.onSelected(i),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? cs.primary : cs.outlineVariant,
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcon(
                  _roomIcon(widget.rooms[i]),
                  size: _iconSize,
                  color: selected ? cs.onPrimary : cs.onSurfaceVariant,
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    widget.rooms[i],
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: labelSize,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? cs.onPrimary : cs.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// شبكة الحقول: عمودين، والقيمة الطويلة بتاخد سطر لوحدها.
class _FieldsGrid extends StatelessWidget {
  const _FieldsGrid({required this.rows});

  final List<_Spec> rows;

  static const int _wideValue = 26;

  @override
  Widget build(BuildContext context) {
    final specs = <_Spec>[
      for (final r in rows)
        _Spec(r.label, r.value.isEmpty ? 'لم يحددها' : r.value),
    ];
    final lines = <List<_Spec>>[];
    var pending = <_Spec>[];
    for (final row in specs) {
      if (row.value.length > _wideValue) {
        if (pending.isNotEmpty) {
          lines.add(pending);
          pending = <_Spec>[];
        }
        lines.add(<_Spec>[row]);
      } else {
        pending.add(row);
        if (pending.length == 2) {
          lines.add(pending);
          pending = <_Spec>[];
        }
      }
    }
    if (pending.isNotEmpty) lines.add(pending);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final line in lines)
          Container(
            padding: const EdgeInsets.only(top: 9, bottom: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.divider)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < line.length; i++) ...[
                  if (i > 0) const SizedBox(width: 16),
                  Expanded(child: _cell(context, line[i])),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, _Spec spec) {
    final empty = spec.value == 'لم يحددها';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          spec.label,
          style: TextStyle(
            fontSize: context.sizes.f(2.4 * Sizes.designWidth / 100).clamp(8.5, 10),
            height: 1.2,
            fontWeight: FontWeight.w500,
            color: AppColors.ink2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          spec.value,
          style: TextStyle(
            fontSize: context.sizes.f(3.1 * Sizes.designWidth / 100).clamp(10.5, 13),
            height: 1.55,
            fontWeight: empty ? FontWeight.w400 : FontWeight.w500,
            color: empty ? AppColors.ink3 : AppColors.ink,
          ),
        ),
      ],
    );
  }
}

class _SheetNote extends StatelessWidget {
  const _SheetNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(context.sizes.d(3 * Sizes.designWidth / 100).clamp(9, 13)),
        border: Border.all(color: AppColors.border2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'ملاحظتك',
            style: TextStyle(
              fontSize: context.sizes.f(2.4 * Sizes.designWidth / 100).clamp(8.5, 10),
              fontWeight: FontWeight.w700,
              color: AppColors.orange,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: context.sizes.f(3 * Sizes.designWidth / 100).clamp(10, 12.5),
              height: 1.7,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetCloseButton extends StatelessWidget {
  const _SheetCloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(context.sizes.d(3.4 * Sizes.designWidth / 100).clamp(10, 14));
    return Material(
      color: AppColors.paper,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          height: context.sizes.d(11.4 * Sizes.designWidth / 100).clamp(40, 46),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: AppColors.border2),
          ),
          child: Text(
            'اقفل',
            style: TextStyle(
              fontSize: context.sizes.f(3.2 * Sizes.designWidth / 100).clamp(11, 13.5),
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.label,
    required this.filled,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool filled;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(context.sizes.d(3.4 * Sizes.designWidth / 100).clamp(10, 14));
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: filled ? AppColors.ink : AppColors.paper,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: enabled ? onTap : null,
          child: Container(
            height: context.sizes.d(11 * Sizes.designWidth / 100).clamp(38, 46),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: filled ? null : Border.all(color: AppColors.border2),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: context.sizes.f(3.1 * Sizes.designWidth / 100).clamp(10.5, 13),
                fontWeight: FontWeight.w700,
                color: filled ? AppColors.accentSoft : AppColors.orange,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.url,
    required this.selected,
    required this.onTap,
  });

  final String url;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = context.sizes.d(9.8 * Sizes.designWidth / 100).clamp(32, 42).toDouble();
    final radius = BorderRadius.circular(context.sizes.d(2.6 * Sizes.designWidth / 100).clamp(9, 13));
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: selected ? AppColors.orange : Colors.transparent,
            width: 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: url.isEmpty
              ? const ColoredBox(color: AppColors.paperAlt)
              : Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const ColoredBox(color: AppColors.paperAlt),
                ),
        ),
      ),
    );
  }
}

class _AddThumb extends StatelessWidget {
  const _AddThumb({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final size = context.sizes.d(9.8 * Sizes.designWidth / 100).clamp(32, 42).toDouble();
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(context.sizes.d(2.6 * Sizes.designWidth / 100).clamp(9, 13)),
          border: Border.all(color: AppColors.border2, width: 1.5),
        ),
        child: const CustomPaint(painter: _DashedBorderPainter()),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border2
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(10),
    );
    // حد متقطع تقريبي: شرائح قصيرة على محيط المستطيل.
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 5).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += 9;
      }
    }
    // علامة الزائد.
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawLine(c - const Offset(6, 0), c + const Offset(6, 0), paint);
    canvas.drawLine(c - const Offset(0, 6), c + const Offset(0, 6), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
