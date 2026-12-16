import 'package:flutter/material.dart';
import '../presentation/features/request/order_steps.dart';
import '../core/theme/theme.dart';

/// مدة حركة الشريط. قصيرة عشان تتحس فورية مش تقيلة.
const _kBarMove = Duration(milliseconds: 140);

/// شريط الأوض: قطعة لكل أوضة، وحركة واحدة لما الأوضة تتغير.
class AppRoomsBar extends StatelessWidget {
  const AppRoomsBar({super.key, required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    if (total <= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screenPadding, 0, AppSpace.screenPadding, AppSpace.x1),
      child: _SegmentedBar(
        total: total,
        current: current,
        height: 6,
        gap: AppSpace.x2,
      ),
    );
  }
}

/// شريط الخطوات: خمس قطع، وحركة واحدة لما الخطوة تتغير.
class AppProgressSteps extends StatelessWidget {
  const AppProgressSteps({super.key, required this.steps, required this.current});

  final OrderSteps steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screenPadding, 0, AppSpace.screenPadding, AppSpace.x2),
      child: _SegmentedBar(
        total: steps.total,
        current: steps.clampStep(current),
        height: AppSize.stepBarHeight,
        gap: 5,
      ),
    );
  }
}

/// الشريط نفسه: كل القطع بتتحرك بحركة واحدة، والملء بيمشي بين الخطوتين
/// بدل ما كل قطعة تعمل أنيميشن لوحدها.
class _SegmentedBar extends StatefulWidget {
  const _SegmentedBar({
    required this.total,
    required this.current,
    required this.height,
    required this.gap,
  });

  final int total;
  final int current;
  final double height;
  final double gap;

  @override
  State<_SegmentedBar> createState() => _SegmentedBarState();
}

class _SegmentedBarState extends State<_SegmentedBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _kBarMove,
  );
  late double _from = widget.current.toDouble();

  @override
  void didUpdateWidget(covariant _SegmentedBar old) {
    super.didUpdateWidget(old);
    if (old.current != widget.current) {
      _from = _controller.value == 0
          ? old.current.toDouble()
          : _valueAt(_controller.value);
      _controller.forward(from: 0);
    }
  }

  double _valueAt(double t) =>
      _from + (widget.current.toDouble() - _from) * Curves.easeOutCubic.transform(t);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final value = _controller.isAnimating || _controller.value > 0
            ? _valueAt(_controller.value)
            : widget.current.toDouble();
        return Row(
          children: [
            for (var i = 0; i < widget.total; i++) ...[
              if (i > 0) SizedBox(width: widget.gap),
              Expanded(
                child: _Segment(
                  height: widget.height,
                  fill: (value - i).clamp(0.0, 1.0),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// قطعة واحدة: المسار الفاتح، والملء اللي بيمشي فوقه.
class _Segment extends StatelessWidget {
  const _Segment({required this.height, required this.fill});

  final double height;
  final double fill;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.stepTrack,
        borderRadius: BorderRadius.circular(3),
      ),
      child: fill <= 0
          ? null
          : ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: fill,
                child: ColoredBox(
                  color: fill >= 1 ? AppColors.stepDone : AppColors.primary,
                ),
              ),
            ),
    );
  }
}
