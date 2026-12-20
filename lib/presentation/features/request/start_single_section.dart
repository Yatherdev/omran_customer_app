// بداية طلب مفرد لقسم واحد، من شاشة كل الأقسام ومن شبكة الأقسام اللي على
// الرئيسية. الكود ده كان جوه SingleSectionsScreen، واتنقل هنا عشان المكانين
// يستخدموه من غير تكرار.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/nav_guard.dart';
import '../../../core/app_error_reporter.dart';
import '../../../core/app_failure.dart';
import '../../../core/error_log.dart';
import '../../../core/kit/app_sections.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import 'full_furnishing_journey.dart';
import 'journey_controller.dart';
import 'section_content.dart';

/// بيبدأ طلب مفرد بالقسم [section]: مسودة بالقسم + أوضة واحدة محفوظة في
/// الطلب، وبعدها بيفتح الرحلة. بيرجع نص الخطأ اللي يتعرض للعميل، أو `null`
/// لو المشي تمام.
///
/// [screen] اسم الشاشة اللي بدأت الطلب، بيتسجل مع أي خطأ عشان نعرف مصدره.
/// [openRoomPicker] true بس من شاشة كل الأقسام: هناك الاختيار بيفتح
/// شاشة الأوضة زي ما كان، ومن شبكة الرئيسية بندخل الكاميرا على طول.
Future<String?> startSingleSection({
  required BuildContext context,
  required WidgetRef ref,
  required OmranSection section,
  required String screen,
  bool openRoomPicker = false,
}) async {
  try {
    final name = section.title.trim();
    final rows = await ref.read(catalogRepositoryProvider).fetchCategories();
    final byName = <String, Category>{
      for (final c in rows) c.nameAr.trim(): c,
    };
    // القسم لازم يكون له فئة في الداتابيز قبل ما نحفظ أي حاجة، وإلا الطلب
    // بيتسجل من غير قسم ورسالة الخطأ تبقى عامة.
    final category = byName[name];
    if (category == null || category.id.isEmpty) {
      // مش خطأ شبكة: القسم نفسه مش موجود في الكتالوج، وبيتسجل بكوده عشان
      // نعرف أي قسم اللي ناقص.
      AppErrorReporter.instance.report(
        screen: screen,
        operation: 'start_single_section',
        failure: const AppFailure(
          kind: AppFailureKind.notFound,
          message: 'القسم مش موجود في الكتالوج.',
          code: 'CATEGORY-404',
        ),
      );
      return 'القسم «$name» مش متاح دلوقتي، جرّب تاني بعد شوية.';
    }
    final categoryId = category.id;
    final room = PickedRoom(
      roomKey: roomKeyFor(name),
      categoryId: categoryId,
      nameAr: name,
    );
    final repo = ref.read(requestRepositoryProvider);
    final id = await repo.createDraft(categoryId: categoryId);
    // الأوضة بتتحفظ في الطلب من الأول، فالرحلة تعرف قسمها وأسئلته ومقاساته،
    // وشاشة اختيار الأوضة تفتح والقسم مختار.
    await repo.saveJourneyRooms(
      id,
      <Map<String, dynamic>>[emptyRoom(room)],
      categoryId: categoryId,
    );
    // الخطة بتتقرا من الكنترولر قبل ما الشاشة تفتح، فالشريط بيظهر بعدد
    // الخطوات الصح من أول لحظة — مش برقم مخمّن يتغيّر بعد ثانية.
    await ref.read(journeyControllerProvider(id).notifier).ensureRead();
    if (!context.mounted) return null;
    if (openRoomPicker) {
      pushOnce(context, '/request/$id/rooms');
      return null;
    }
    // الأوضة اتحفظت في الطلب فوق، فبندخل على الكاميرا على طول - مفيش خطوة
    // اختيار أوضة تانية مهما كان القسم.
    pushOnce(context, '/request/$id/room/0/camera');
    return null;
  } catch (e) {
    logError('start_single_section', e);
    // الخطأ بيتسجل بمكانه في اللوج، والعميل بيشوف الرسالة بس.
    AppErrorReporter.instance.report(
      screen: screen,
      operation: 'start_single_section',
      error: e,
    );
    return 'مش قادرين نبدأ الطلب، جرّب تاني.';
  }
}
