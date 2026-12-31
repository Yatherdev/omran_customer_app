// تحديث تلقائي عند رجوع التطبيق من الخلفية.
//
// المشكلة اللي بيحلها: المستخدم يخرج من التطبيق ويرجع بعد ساعة، يلاقي نفس
// البيانات القديمة لأن مفيش أي حاجة بتطلب تحديث. هنا بنعيد تشغيل قناة
// الـrealtime، وكل مزوّد بيسمع منها بيجيب آخر حالة على طول.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/realtime_db_tick.dart';

class RefreshOnResume extends ConsumerStatefulWidget {
  const RefreshOnResume({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<RefreshOnResume> createState() => _RefreshOnResumeState();
}

class _RefreshOnResumeState extends ConsumerState<RefreshOnResume>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // قناة جديدة = كل الشاشات اللي بتسمع منها بتعيد القراءة.
      for (final kind in DbTickKind.values) {
        ref.invalidate(realtimeTickProvider(kind));
      }
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
