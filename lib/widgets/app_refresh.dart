import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/theme.dart';

/// السحب لتحت لتحديث الداتا — واحد لكل الشاشات.
///
/// المحتوى القديم بيفضل ظاهر لحد ما الجديد يوصل (مفيش سكيليتون ومفيش مسح)،
/// ولو الجلب فشل الشاشة بتعرض اللي عندها والمحاولة التانية بالسحب.
class AppRefresh extends StatefulWidget {
  const AppRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  /// بيرجّع Future بيخلص لما الجلب يخلص — عشان الشريط يقف في وقته.
  final Future<void> Function() onRefresh;

  /// لازم يكون سكرولابل (ListView / CustomScrollView / SingleChildScrollView).
  final Widget child;

  @override
  State<AppRefresh> createState() => _AppRefreshState();
}

class _AppRefreshState extends State<AppRefresh> {
  /// أقل مدة يبان فيها الشريط: تحديث سريع مابيخليش الشريط يلمع ويختفي
  /// في نفس الفريم — بيبان مدة تلاحظها العين وبعدها يروح.
  static const Duration minVisible = Duration(milliseconds: 350);

  bool _busy = false;

  Future<void> _run() async {
    if (_busy) return;
    setState(() => _busy = true);
    final startedAt = DateTime.now();
    try {
      await widget.onRefresh();
    } finally {
      final shown = DateTime.now().difference(startedAt);
      final left = minVisible - shown;
      if (left > Duration.zero) await Future<void>.delayed(left);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // السحب من غير أي مؤشر دايرة خالص: مؤشر الـRefreshIndicator
        // بيرسم ظلّه حتى لو لونه شفاف (النقطة السودا)، فبنستخدم نسخة
        // من غير مؤشر، والشريط الرفيع تحت هو اللي بيقول إن فيه تحديث شغال.
        RefreshIndicator.noSpinner(
          onRefresh: _run,
          child: widget.child,
        ),
        if (_busy)
          PositionedDirectional(
            start: 0,
            end: 0,
            top: 0,
            child: SizedBox(
              height: 2.5,
              child: LinearProgressIndicator(
                minHeight: 2.5,
                backgroundColor: AppColors.page,
                color: AppColors.primary,
              ),
            ),
          ),
      ],
    );
  }
}

/// بيحدّث اللي الشاشة بتقراه من السيرفر ويسيب المحتوى القديم لو فشل.
///
/// [providers] هي الـproviders اللي الشاشة بترسم منها؛ بنبطّلها ونستنى
/// القراية الجديدة. أي فشل بيتاكل هنا عن قصد: الشاشة عندها المحتوى القديم
/// ورسالة الخطأ بتاعتها.
Future<void> refreshAll(WidgetRef ref, List<ProviderOrFamily> providers) async {
  final waits = <Future<void>>[];
  for (final provider in providers) {
    ref.invalidate(provider);
    final wait = _nextValue(ref, provider);
    if (wait != null) waits.add(wait);
  }
  if (waits.isEmpty) return;
  // بنستنى القراية الجديدة فعلًا: الشريط بيفضل شغال طول ما الجلب شغال،
  // ومابيقفش قبل ما الداتا توصل.
  await Future.wait(waits);
}

/// القيمة الجديدة بعد التبطيل. الـprovider اللي مش async بيرجع null
/// (مفيش حاجة نستناها). أي فشل بيتاكل هنا: الشاشة عندها المحتوى القديم
/// ورسالة الخطأ بتاعتها.
Future<void>? _nextValue(WidgetRef ref, ProviderOrFamily provider) {
  Future<Object?> next;
  if (provider is FutureProvider) {
    next = ref.read(provider.future);
  } else if (provider is StreamProvider) {
    next = ref.read(provider.future);
  } else if (provider is AsyncNotifierProvider) {
    next = ref.read(provider.future);
  } else {
    return null;
  }
  return next.then<void>((Object? _) {}, onError: (Object _) {});
}
