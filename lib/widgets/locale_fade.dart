import 'package:flutter/material.dart';

/// بيفتح النص اللي جواه لما اللغة تتغير، بنفس مدة حركة مفتاح اللغة، بدل ما
/// النص يتقفش على أول فريم والمفتاح لسه بيتقلب. لو الأنيميشن مقفول في
/// إعدادات التليفون بيتبدّل على طول.
class LocaleFade extends StatelessWidget {
  const LocaleFade({super.key, required this.child});

  final Widget child;

  static const Duration duration = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final code = Localizations.localeOf(context).languageCode;
    return AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.topStart,
        children: [...previous, if (current != null) current],
      ),
      child: KeyedSubtree(key: ValueKey<String>(code), child: child),
    );
  }
}
