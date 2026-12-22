// ريندر صفحة «التنفيذ والتسليم» — الاتجاه المدموج على ٣٩٠.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:omran/core/theme/theme.dart';
import 'package:omran/presentation/features/journey/journey_shared.dart';
import 'package:omran/presentation/features/journey/production_data.dart';
import 'package:omran/presentation/features/journey/production_view.dart';

import '../support/fonts.dart';

List<ProductionStage> _stages() => const [
  ProductionStage(
    key: 'manufacturing',
    title: 'التصنيع',
    state: StageState.current,
    happenedOn: '2026-12-22',
    expectedOn: '2027-01-05',
    note: 'تم توفير الخامات ودخول الشغل الى الورشه',
    photos: [
      {'path': 'a.jpg'},
      {'path': 'b.jpg'},
    ],
  ),
  ProductionStage(
    key: 'finishing',
    title: 'التشطيب',
    state: StageState.next,
    expectedOn: '2027-01-12',
  ),
  ProductionStage(
    key: 'handover',
    title: 'التسليم',
    state: StageState.next,
    expectedOn: '2027-01-21',
  ),
];

Widget _host() => MaterialApp(
  home: Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: AppColors.page,
      appBar: const JourneyAppBar(
        title: 'التنفيذ والتسليم',
        reference: 'OM-001170',
      ),
      body: ProductionView(
        progressLabel: 'مدة التنفيذ',
        progressValue: 'يوم ١ من ٣٠',
        progress: 1 / 30,
        progressNote: 'فاضل ٢٩ يوم · التسليم المتوقع ٢١ يناير ٢٠٢٧',
        currentTitle: 'التصنيع',
        currentSubtitle: 'بدأت ٢٢ ديسمبر ٢٠٢٦',
        currentNote: 'تم توفير الخامات ودخول الشغل الى الورشه',
        facts: const [
          ('رقم الطلب', 'OM-001170'),
          ('بداية التنفيذ', '٢٢ ديسمبر ٢٠٢٦'),
          ('التسليم المتوقع', '٢١ يناير ٢٠٢٧'),
        ],
        stages: _stages(),
        onChat: () {},
        onStageTap: (_) {},
        dayNumber: 1,
        totalDays: 30,
      ),
    ),
  ),
  theme: buildAppTheme(
    const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
  ),
  debugShowCheckedModeBanner: false,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
    await loadAppFonts();
  });

  testWidgets('ريندر الاتجاه المدموج', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/production_merged_390.png'),
    );
  });
}
