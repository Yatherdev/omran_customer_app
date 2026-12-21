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
  bool _busy = false;

  Future<void> _run() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // السحب نفسه من غير دايرة: لون شفاف عشان ما يبانش المؤشر الدائري،
        // والشريط الرفيع تحت هو اللي بيقول إن فيه تحديث شغال.
        RefreshIndicator(
          onRefresh: _run,
          color: Colors.transparent,
          backgroundColor: Colors.transparent,
          displacement: 0,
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
  for (final provider in providers) {
    ref.invalidate(provider);
  }
}
