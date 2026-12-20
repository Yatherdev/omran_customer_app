import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/theme.dart';

/// السحب لتحت لتحديث الداتا — واحد لكل الشاشات.
///
/// المحتوى القديم بيفضل ظاهر لحد ما الجديد يوصل (مفيش سكيليتون ومفيش مسح)،
/// ولو الجلب فشل الشاشة بتعرض اللي عندها والمحاولة التانية بالسحب.
class AppRefresh extends StatelessWidget {
  const AppRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  /// بيرجّع Future بيخلص لما الجلب يخلص — عشان المؤشر يقفل في وقته.
  final Future<void> Function() onRefresh;

  /// لازم يكون سكرولابل (ListView / CustomScrollView / SingleChildScrollView).
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      // المؤشر بينزل من فوق في RTL زي LTR — المسافة دي بتخليه تحت الهيدر.
      displacement: 28,
      child: child,
    );
  }
}

/// بيحدّث اللي الشاشة بتقراه من السيرفر ويسيب المحتوى القديم لو فشل.
///
/// [providers] هي الـproviders اللي الشاشة بترسم منها؛ بنبطّلها ونستنى
/// القراية الجديدة. أي فشل بيتاكل هنا عن قصد: الشاشة عندها المحتوى القديم
/// ورسالة الخطأ بتاعتها.
Future<void> refreshAll(
  WidgetRef ref,
  List<FutureProvider<dynamic>> providers,
) async {
  for (final provider in providers) {
    ref.invalidate(provider);
  }
  for (final provider in providers) {
    try {
      await ref.read(provider.future);
    } catch (_) {
      // المحتوى القديم بيفضل معروض.
    }
  }
}
