// شيت صور الطلب: الإضافة والحذف ظاهرين وشغالين على طلب مُرسَل،
// وصور المكان بحد ٤ زي بلوك «صور المكان» في نفس الشاشة.
//
// شغّله بـ: flutter test test/requests/photos_sheet_actions_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// ignore: depend_on_referenced_packages
import 'package:yet_another_json_isolate/yet_another_json_isolate.dart';

import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/catalog_repository.dart';
import 'package:omran/data/inspection_repository.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/requests/detail/request_overview.dart';

import '../support/fonts.dart';
import 'package:omran/l10n/app_localizations.dart';

/// عميل وهمي: الشيت بيقرأ الريبو بس، ومفيش أي نداء شبكة في التست.
SupabaseClient _fakeClient() => SupabaseClient(
      'https://fake.supabase.co',
      'anon-key',
      isolate: YAJsonIsolate(),
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );

class _FakeRequestRepo extends RequestRepository {
  _FakeRequestRepo() : super(_fakeClient());

  final List<RequestPhoto> rows = <RequestPhoto>[];

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async =>
      List<RequestPhoto>.of(rows);

  @override
  Future<RequestPhoto> addPhoto({
    required String requestId,
    String? slotKey,
    required List<int> bytes,
    String kind = 'reference',
    String contentType = 'image/jpeg',
    String? note,
    int sort = 0,
    int roomIndex = 0,
    String? roomId,
    String ext = 'jpg',
    String? folder,
    bool linkRoom = true,
  }) async {
    final photo = RequestPhoto(
      id: 'p${rows.length + 1}',
      requestId: requestId,
      slotKey: slotKey,
      kind: kind,
      storagePath: folder == null
          ? '$requestId/p${rows.length + 1}.$ext'
          : '$requestId/$folder/p${rows.length + 1}.$ext',
      note: note,
      sort: sort,
      roomIndex: roomIndex,
    );
    rows.add(photo);
    return photo;
  }

  @override
  Future<void> deletePhoto(RequestPhoto photo) async {
    rows.removeWhere((p) => p.id == photo.id);
  }
}

class _FakeCatalogRepo extends CatalogRepository {
  _FakeCatalogRepo() : super(_fakeClient());

  @override
  Future<Map<String, String>> signedUrls(
    String bucket,
    Iterable<String> paths,
  ) async =>
      <String, String>{
        for (final p in paths) p: 'https://example.test/$p',
      };
}

class _FakePicker extends ImagePickerPlatform with MockPlatformInterfaceMixin {
  _FakePicker(this.files);

  List<XFile> files;
  int calls = 0;

  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async {
    calls++;
    return files;
  }
}

XFile _picked(String name) => XFile.fromData(
      Uint8List.fromList(<int>[1, 2, 3, 4]),
      name: name,
      mimeType: 'image/jpeg',
    );

RequestPhoto _photo(String id, {String kind = 'reference'}) => RequestPhoto(
      id: id,
      requestId: 'r1',
      slotKey: null,
      kind: kind,
      storagePath: 'r1/$id.jpg',
    );

Widget _app({
  required String status,
  required _FakeRequestRepo repo,
}) =>
    ProviderScope(
      overrides: [
        requestRepositoryProvider.overrideWithValue(repo),
        catalogRepositoryProvider.overrideWithValue(_FakeCatalogRepo()),
        orderReviewProvider.overrideWith((ref, id) async => <String, dynamic>{}),
        orderJourneyProvider.overrideWith((ref, id) async => <String, dynamic>{}),
        orderPaymentsProvider
            .overrideWith((ref, id) async => const <OrderPaymentRow>[]),
        myDuePaymentsProvider
            .overrideWith((ref) async => const <String, DuePayment>{}),
        requestInspectionProvider.overrideWith((ref, id) async => null),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(
          const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
        ),
        debugShowCheckedModeBanner: false,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(
              child: RequestOverview(
                request: <String, dynamic>{
                  'id': 'r1',
                  'status': status,
                  'rooms': const <Map<String, dynamic>>[
                    <String, dynamic>{'name_ar': 'المطبخ'},
                  ],
                },
                orderNumber: 'OM-001170',
                statusLabel: 'تم الإرسال',
                photos: List<RequestPhoto>.of(repo.rows),
                urls: <String, String>{
                  for (final p in repo.rows)
                    p.id: 'https://example.test/${p.storagePath}',
                },
              ),
            ),
          ),
        ),
      ),
    );

/// شاشة ٣٩٠ عرض زي أغلب التليفونات — المقاس اللي الشيت بيظهر عليه.
void _phoneSize(WidgetTester tester) {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  addTearDown(tester.view.reset);
}

/// يفتح شيت الصور من خلية «الصور» في «تفاصيل طلبك».
Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.text('الصور'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => Directory.systemTemp.path,
    );
  });

  testWidgets('طلب مُرسَل: أضف صور واحذف الصورة ظاهرين في الشيت',
      (tester) async {
    await loadAppFonts();
    _phoneSize(tester);
    final repo = _FakeRequestRepo()
      ..rows.addAll(<RequestPhoto>[_photo('p1'), _photo('p2'), _photo('p3')]);
    await tester.pumpWidget(_app(status: 'submitted', repo: repo));
    await tester.pumpAndSettle();
    await _openSheet(tester);

    expect(find.text('٣ صور'), findsOneWidget);
    expect(find.text('أضف صور'), findsOneWidget);
    expect(find.text('احذف الصورة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('إضافة صورة من الشيت بتزيد العدد وبتحفظ في الريبو',
      (tester) async {
    await loadAppFonts();
    _phoneSize(tester);
    final picker = _FakePicker(<XFile>[_picked('new.jpg')]);
    ImagePickerPlatform.instance = picker;
    final repo = _FakeRequestRepo()
      ..rows.addAll(<RequestPhoto>[_photo('p1'), _photo('p2')]);
    await tester.pumpWidget(_app(status: 'submitted', repo: repo));
    await tester.pumpAndSettle();
    await _openSheet(tester);

    expect(find.text('صورتان'), findsOneWidget);
    await tester.tap(find.text('أضف صور'));
    await tester.pumpAndSettle();
    expect(find.text('إضافة الصورة'), findsOneWidget);
    await tester.tap(find.text('إضافة'));
    await tester.pumpAndSettle();

    expect(picker.calls, 1);
    expect(repo.rows.length, 3);
    expect(repo.rows.last.kind, 'reference');
    expect(repo.rows.last.storagePath, 'r1/p3.jpg');
    expect(find.text('٣ صور'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('حذف صورة من الشيت بينقص العدد وبيمسحها من الريبو',
      (tester) async {
    await loadAppFonts();
    _phoneSize(tester);
    final repo = _FakeRequestRepo()
      ..rows.addAll(<RequestPhoto>[_photo('p1'), _photo('p2'), _photo('p3')]);
    await tester.pumpWidget(_app(status: 'submitted', repo: repo));
    await tester.pumpAndSettle();
    await _openSheet(tester);

    await tester.tap(find.text('احذف الصورة'));
    await tester.pumpAndSettle();
    expect(find.text('حذف الصورة'), findsOneWidget);
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    expect(repo.rows.length, 2);
    expect(find.text('صورتان'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('صور المكان في الشيت بحد ٤ زي بلوك صور المكان', (tester) async {
    await loadAppFonts();
    _phoneSize(tester);
    final picker = _FakePicker(<XFile>[_picked('new.jpg')]);
    ImagePickerPlatform.instance = picker;
    final repo = _FakeRequestRepo()
      ..rows.addAll(<RequestPhoto>[
        for (var i = 1; i <= 4; i++) _photo('pl$i', kind: 'place'),
      ]);
    await tester.pumpWidget(_app(status: 'submitted', repo: repo));
    await tester.pumpAndSettle();
    await _openSheet(tester);

    await tester.tap(find.text('صور المكان'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أضف صور'));
    await tester.pumpAndSettle();

    expect(find.text('مسموح بـ٤ صور للمكان'), findsOneWidget);
    expect(picker.calls, 0);
    expect(repo.rows.length, 4);
  });
}
