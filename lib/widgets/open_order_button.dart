import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../core/theme/theme.dart';

/// زر «ابدأ طلب جديد» على شكل كاميرا زجاجية.
///
/// وهو قافل: دايرة قطرها قد ارتفاع الزر، وراها بلور لصورة البطاقة اللي
/// وراها، وفوق البلور البراند أورنج بشفافية، وفي نص الدايرة أيقونة كاميرا
/// كريمي.
/// أول ما يترسم: يستنى ثانيتين، وبعدها يعمل ٣ دورات فتح وقفل، كل دورة ٤
/// ثواني (١.٦ فتح + ٠.٨ مفتوح + ١.٦ قفل)، وبعد كده يفضل دايرة ومش بيتحرك
/// تاني لوحده.
/// أي دوسة بتوقف الحركة زي ما هي، وبعدها بتفتح شاشة الطلب.
class OpenOrderButton extends StatefulWidget {
  const OpenOrderButton({
    super.key,
    required this.height,
    required this.color,
    required this.label,
    required this.labelStyle,
    required this.radius,
    required this.onTap,
    this.glassColor = AppColors.openOrderGlass,
  });

  /// ارتفاع الزر الحالي في التطبيق. قطر الدايرة = نفس الرقم ده.
  final double height;

  /// لون الزر الحالي. بيبقى صريح في وضع الفتحة.
  final Color color;

  /// نص الزر الحالي: «ابدأ طلب جديد».
  final String label;

  /// ستايل نص الزر الحالي. لون النص هو نفسه لون الأيقونة والإطار.
  final TextStyle labelStyle;

  /// نصف قطر الزر الحالي، بيتستخدم في وضع الفتحة.
  final BorderRadius radius;

  /// نفس اللي الزر بيعمله دلوقتي: يفتح شاشة الطلب.
  final VoidCallback onTap;

  /// براند أورنج #C8742C بشفافية ٦٨٪، يعني حوالي ثلث الصورة بيعدي منه.
  final Color glassColor;

  @override
  State<OpenOrderButton> createState() => _OpenOrderButtonState();
}

class _OpenOrderButtonState extends State<OpenOrderButton>
    with SingleTickerProviderStateMixin {
  /// الدورة الكاملة: ١.٦ + ٠.٨ + ١.٦ = ٤ ثواني.
  static const Duration _cycle = Duration(milliseconds: 4000);

  /// ثانيتين راحة قبل أول فتح.
  static const Duration _startDelay = Duration(seconds: 2);

  /// عدد الدورات.
  static const int _cycles = 4;

  late final AnimationController _controller;

  /// 0 = دايرة مقفولة، 1 = الزرار مفتوح بالكامل.
  late final Animation<double> _open = _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _cycle);
    _runCycles();
  }

  /// مدة الفتح أو القفل الواحد.
  static const Duration _half = Duration(milliseconds: 1600);

  /// قد إيه الزرار بيفضل مفتوح في نص الدورة.
  static const Duration _holdOpen = Duration(milliseconds: 800);

  /// ثانيتين سكون على الدايرة، بعدها ٤ دورات، وآخر مرة يفضل مفتوح.
  Future<void> _runCycles() async {
    await Future<void>.delayed(_startDelay);
    if (!mounted) {
      return;
    }
    for (int i = 0; i < _cycles; i++) {
      await _openTo(1);
      if (!mounted) {
        return;
      }
      await Future<void>.delayed(_holdOpen);
      if (!mounted) {
        return;
      }
      await _openTo(0);
      if (!mounted) {
        return;
      }
    }
    // آخر مرة: يفتح ويفضل مفتوح، مش بيرجع للدايرة.
    await _openTo(1);
  }

  /// بيفتح أو يقفل لحد القيمة المطلوبة، والمدة على قد المسافة الباقية.
  Future<void> _openTo(double target) {
    final double remaining = (target - _controller.value).abs();
    if (remaining == 0) {
      return Future<void>.value();
    }
    return _controller.animateTo(
      target,
      duration: Duration(
        milliseconds: (_half.inMilliseconds * remaining).round(),
      ),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    // الحركة تقف مكانها، وبعدها شاشة الطلب زي الأول.
    _controller.stop();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final Color ink = widget.labelStyle.color ?? AppColors.openOrderInk;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double height = widget.height;
        // عرض الزر المفتوح: عرض البطاقة. لو مش متحدد، نرجع لقطر الدايرة.
        final double openWidth =
            constraints.maxWidth.isFinite ? constraints.maxWidth : height;
        return Align(
          alignment: Alignment.center,
          child: AnimatedBuilder(
            animation: _open,
            builder: (BuildContext context, Widget? child) {
              final double open = _open.value;
              final double width = height + (openWidth - height) * open;
              final BorderRadius radius = BorderRadius.lerp(
                    BorderRadius.circular(height / 2),
                    widget.radius,
                    open,
                  ) ??
                  widget.radius;
              // النص بيظهر في النص التاني من الفتح، وبيختفي في النص الأول
              // من القفل.
              final double labelOpacity =
                  ((open - 0.5) / 0.5).clamp(0.0, 1.0).toDouble();
              // الأيقونة بتختفي في النص الأول من الفتح، وبترجع في النص
              // الأخير من القفل.
              final double iconOpacity =
                  (1 - open * 2).clamp(0.0, 1.0).toDouble();
              final Color fill =
                  Color.lerp(widget.glassColor, widget.color, open) ??
                      widget.color;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _handleTap,
                child: Container(
                  width: width,
                  height: height,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: AppColors.openOrderShadow,
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: radius,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        // الزجاج: بلور لصورة البطاقة اللي ورا الزر.
                        if (open < 1)
                          BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                            child: const SizedBox.expand(),
                          ),
                        // لون البراند فوق البلور.
                        ColoredBox(color: fill),
                        // إطار كريمي ١ بكسل.
                        Opacity(
                          opacity: 0.30,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: radius,
                              border: Border.all(color: ink, width: 1),
                            ),
                          ),
                        ),
                        // نفس الإطار بس أفتح في الحد العلوي.
                        Opacity(
                          opacity: 0.55,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: radius,
                              border: Border(
                                top: BorderSide(color: ink, width: 1),
                              ),
                            ),
                          ),
                        ),
                        // أيقونة الكاميرا في نص الدايرة، ومابتتحركش من مكانها.
                        Center(
                          child: Opacity(
                            opacity: iconOpacity,
                            child: Transform.translate(
                              offset: const Offset(0, 1),
                              child: Icon(
                                Icons.photo_camera_outlined,
                                size: height * 0.42,
                                color: ink,
                              ),
                            ),
                          ),
                        ),
                        // النص: عرضه ثابت بعرض البطاقة الكاملة، فمش بيتزنق
                        // ومش بيتقطع وهو بيظهر.
                        Positioned.fill(
                          child: OverflowBox(
                            maxWidth: openWidth,
                            alignment: Alignment.center,
                            child: Opacity(
                              opacity: labelOpacity,
                              child: Center(
                                child: Text(
                                  widget.label,
                                  style: widget.labelStyle,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  // خلي الصندوق يلزق في الحروف بدل ما ياخد مسافة زيادة فوقها،
                                  // وبعدها السنترة بتبقى مظبوطة بالعين مش بالحساب.
                                  textHeightBehavior:
                                      const TextHeightBehavior(
                                    applyHeightToFirstAscent: false,
                                    applyHeightToLastDescent: false,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
