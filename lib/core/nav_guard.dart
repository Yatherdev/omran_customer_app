import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

// بوابة التنقل بين شاشات الرحلة.
//
// الشاشات بتستخدم [pushOnce] بدل `context.push` مباشرة. السبب: صفحتين
// لنفس المسار ليهم نفس المفتاح، فلو دوسة اتكررت (أو نداءين ورا بعض) الـ
// Navigator بيرمي `!_keyReservation.contains(key)` والتطبيق يقع على
// «حصلت مشكلة». البوابة دي بتمنع النداء التاني لنفس الشاشة.

String? _lastRoute;
DateTime? _lastAt;

/// أقصى مدة بتتحسب فيها الدوسة التانية «نفس الدوسة».
const Duration pushGuardWindow = Duration(milliseconds: 700);

/// بيفتح [route] مرة واحدة. النداء التاني لنفس المسار في خلال
/// [pushGuardWindow] بيتم تجاهله بهدوء.
void pushOnce(BuildContext context, String route) {
  final now = DateTime.now();
  if (_lastRoute == route &&
      _lastAt != null &&
      now.difference(_lastAt!) < pushGuardWindow) {
    return;
  }
  // الشاشة موجودة خلاص في الستاك (زي «تعديل» من المراجعة والكاميرا تحتها):
  // بنرجع لها بدل ما نفتح نسخة تانية بنفس المفتاح — النسخة التانية هي اللي
  // بتوقع الـNavigator بـ!_keyReservation.contains(key).
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    final stack = <String>[
      for (final m in router.routerDelegate.currentConfiguration.matches)
        m.matchedLocation,
    ];
    final at = stack.lastIndexOf(route);
    if (at >= 0) {
      final back = stack.length - 1 - at;
      for (var i = 0; i < back; i++) {
        if (!context.canPop()) break;
        context.pop();
      }
      return;
    }
  }
  _lastRoute = route;
  _lastAt = now;
  context.push(route);
}

/// نفس البوابة لـ[pushReplacement].
void replaceOnce(BuildContext context, String route) {
  final now = DateTime.now();
  if (_lastRoute == route &&
      _lastAt != null &&
      now.difference(_lastAt!) < pushGuardWindow) {
    return;
  }
  _lastRoute = route;
  _lastAt = now;
  context.pushReplacement(route);
}

/// بيتصفّر بين التستات.
@visibleForTesting
void resetPushGuard() {
  _lastRoute = null;
  _lastAt = null;
}
