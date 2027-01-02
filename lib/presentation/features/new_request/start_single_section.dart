// بداية طلب لقسم واحد من شبكة الأقسام اللي على الرئيسية: مسودة بالقسم +
// أوضة واحدة محفوظة، وبعدها رحلة التسعة خطوات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/nav_guard.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/app_error_reporter.dart';
import '../../../core/app_failure.dart';
import '../../../core/error_log.dart';
import '../../../widgets/app_sections.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import 'room_category.dart';
import 'room_journey.dart';
import 'section_content.dart';

/// بيبدأ طلب مفرد بالقسم [section]: مسودة بالقسم + أوضة واحدة محفوظة في
/// الطلب، وبعدها بيفتح الرحلة. بيرجع نص الخطأ اللي يتعرض للعميل، أو `null`
/// لو المشي تمام.
///
/// [screen] اسم الشاشة اللي بدأت الطلب، بيتسجل مع أي خطأ عشان نعرف مصدره.
Future<String?> startSingleSection({
  required BuildContext context,
  required WidgetRef ref,
  required OmranSection section,
  required String screen,
}) async {
  // نصوص الشاشة بتتقري قبل أي انتظار: الشاشة ممكن تتقفل في النص.
  final l10n = AppLocalizations.of(context);
  try {
    final name = section.title.trim();
    // الكتالوج بيتقري من الكاش لو موجود؛ ولو القراءة فشلت بنقراه تاني
    // هنا عشان «القسم مش موجود» تبقى حقيقية مش نتيجة قراءة قديمة فشلت.
    List<Category> rows;
    try {
      rows = await ref.read(categoriesProvider.future);
    } catch (_) {
      ref.invalidate(categoriesProvider);
      rows = await ref.read(catalogRepositoryProvider).fetchCategories();
    }
    // القسم لازم يكون له فئة في الداتابيز قبل ما نحفظ أي حاجة، وإلا الطلب
    // بيتسجل من غير قسم ورسالة الخطأ تبقى عامة.
    // نفس البحث المطبَّع اللي في شاشة اختيار الأوضة (همزات/تشكيل/مسافات)،
    // وإلا أي فرق كتابة بيخلي القسم «مش متاح» رغم إنه موجود.
    final index = CategoryIndex(<String, String>{
      for (final c in rows) c.nameAr: c.id,
    });
    final categoryId = index.idFor(name, roomKey: roomKeyFor(name)) ?? '';
    if (categoryId.isEmpty) {
      // مش خطأ شبكة: القسم نفسه مش موجود في الكتالوج، وبيتسجل بكوده عشان
      // نعرف أي قسم اللي ناقص.
      AppErrorReporter.instance.report(
        screen: screen,
        operation: 'start_single_section',
        failure: const AppFailure(
          kind: AppFailureKind.notFound,
          message: 'القسم مش موجود في الكتالوج.',
          messageEn: kFailureEnCategoryMissing,
          code: 'CATEGORY-404',
        ),
      );
      return l10n.categoryNotAvailable(name);
    }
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
    if (!context.mounted) return null;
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
    return l10n.couldNotStart;
  }
}
