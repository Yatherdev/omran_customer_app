// اتجاهات تصميم صفحة المرحلة — للعرض على صاحب المنتج قبل التنفيذ النهائي.
//
// الاتجاه أ: «الرحلة» — الشاشة الحقيقية في lib (هيدر غامق، جاليري، ملاحظة،
// مسار كامل تحت).
// الاتجاه ب: «الألبوم» — الصورة أول حاجة: هيرو بملء العرض والاسم فوقه،
// شريط مراحل مضغوط تحته، وملاحظة الورشة في كارت، وزرار المحادثة ثابت تحت.
// الاتجاه ج: «الخط الزمني» — صفحة تحريرية فاتحة: عمود زمني بالتواريخ على
// اليمين، والمرحلة الحالية مفتوحة بموزاييك صور ونص تحتها.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/presentation/features/journey/production_data.dart';
import 'package:omran/presentation/features/journey/stage_detail_screen.dart';

import '../support/fonts.dart';

class _FakeJourney implements JourneyRepository {
  _FakeJourney(this.data);
  final Map<String, dynamic> data;
  @override
  Future<Map<String, dynamic>> stages(String requestId) async => data;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Map<String, dynamic> _photo(String id) => <String, dynamic>{
  'id': id,
  'path': 'uid/r1/$id.jpg',
  'position': 1,
};

final _data = <String, dynamic>{
  'order_number': 'OM-001170',
  'lead_days': 30,
  'elapsed_days': 4,
  'delivery_date': '2027-01-21',
  'records': <Map<String, dynamic>>[
    <String, dynamic>{
      'stage_key': 'manufacturing',
      'happened_on': '2026-12-22',
      'expected_on': '2027-01-05',
      'note': 'قص الخشب وتركيب الهيكل جوه الورشة، والدهان الأول خلص',
      'photos': <Map<String, dynamic>>[
        _photo('a'),
        _photo('b'),
        _photo('c'),
        _photo('d'),
      ],
    },
  ],
};

/// صور الـfixtures مفكوكة مرة واحدة: الرسم محتاج ui.Image جاهزة، وفكّها
/// لازم يكون جوه runAsync وإلا بتفضل مش مرسومة في التست.
final Map<String, ui.Image> _decoded = <String, ui.Image>{};

Future<void> _decodeFixtures() async {
  for (final n in <int>[1, 2, 3, 4]) {
    final codec = await ui.instantiateImageCodec(
      File('test/design/fixtures/photo$n.png').readAsBytesSync(),
    );
    final frame = await codec.getNextFrame();
    _decoded['$n'] = frame.image;
  }
}

ui.Image _imageFor(String url) {
  final n = url.contains('b')
      ? '2'
      : url.contains('c')
      ? '3'
      : url.contains('d')
      ? '4'
      : '1';
  return _decoded[n]!;
}

Uint8List _photoBytes(String url) {
  final n = url.contains('b')
      ? 2
      : url.contains('c')
      ? 3
      : url.contains('d')
      ? 4
      : 1;
  return File('test/design/fixtures/photo$n.png').readAsBytesSync();
}

Widget _img(String url, {BoxFit fit = BoxFit.cover}) =>
    RawImage(image: _imageFor(url), fit: fit);

Widget _wrap(Widget child, {Size size = const Size(390, 844)}) => ProviderScope(
  overrides: [
    journeyRepositoryProvider.overrideWith((ref) => _FakeJourney(_data)),
    realtimeClientProvider.overrideWithValue(null),
    // صور المرحلة من fixtures بدل الشبكة.
    stageImageBuilderProvider.overrideWithValue(
      (url) => SizedBox.expand(child: _img(url)),
    ),
    // لينكات الصور وهمية: الشاشة الحقيقية بتجيبها من الـstorage.
    stagePhotoUrlsProvider.overrideWith(
      (ref, args) async => const <String>[
        'https://example.com/a.jpg',
        'https://example.com/b.jpg',
        'https://example.com/c.jpg',
        'https://example.com/d.jpg',
      ],
    ),
  ],
  child: MaterialApp(
    theme: buildAppTheme(
      Sizes(width: size.width, height: size.height, scale: 1, textScale: 1),
    ),
    debugShowCheckedModeBanner: false,
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: Directionality(textDirection: TextDirection.rtl, child: child),
    ),
  ),
);

// ---------------------------------------------------------------------------
// الاتجاه ب: «الألبوم»
// ---------------------------------------------------------------------------
class _AlbumStagePage extends StatelessWidget {
  const _AlbumStagePage();

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    const urls = <String>[
      'https://example.com/a.jpg',
      'https://example.com/b.jpg',
      'https://example.com/c.jpg',
      'https://example.com/d.jpg',
    ];
    return Scaffold(
      backgroundColor: AppColors.page,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              SizedBox(
                height: 320,
                child: PageView.builder(
                  itemCount: urls.length,
                  itemBuilder: (_, i) => SizedBox.expand(child: _img(urls[i])),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: <Color>[
                        AppColors.heading.withValues(alpha: 0.82),
                        AppColors.heading.withValues(alpha: 0.15),
                        Colors.transparent,
                      ],
                      stops: const <double>[0, 0.45, 1],
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                top: 0,
                start: 0,
                end: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s12,
                      vertical: AppSpace.s8,
                    ),
                    child: Row(
                      children: [
                        _RoundIconButton(
                          icon: Icons.arrow_forward,
                          onTap: () {},
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s10,
                            vertical: AppSpace.s4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.heading.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            '٤ صور',
                            style: text.caption.copyWith(
                              color: AppColors.onDarkSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                start: AppSpace.screenPadding,
                end: AppSpace.screenPadding,
                bottom: AppSpace.s16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'المرحلة ١ من ٣',
                      style: text.caption.copyWith(
                        color: AppColors.onDarkSoft.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      'التصنيع',
                      style: text.pageTitle.copyWith(
                        color: AppColors.onDarkSoft,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s6),
                    Row(
                      children: [
                        _Pill(
                          label: 'شغالة دلوقتي',
                          bg: AppColors.onDarkSoft.withValues(alpha: 0.22),
                          fg: AppColors.onDarkSoft,
                        ),
                        const SizedBox(width: AppSpace.s6),
                        Text(
                          'بدأت ٢٢ ديسمبر ٢٠٢٦',
                          style: text.caption.copyWith(
                            color: AppColors.onDarkSoft.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          // شريط الرحلة: ٣ محطات، الحالية مليانة.
          Container(
            margin: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.screenPadding,
              AppSpace.s14,
              AppSpace.screenPadding,
              0,
            ),
            padding: const EdgeInsets.all(AppSpace.s12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.hairline),
              boxShadow: AppShadow.card,
            ),
            child: Row(
              children: [
                _Station(label: 'التصنيع', state: 'now'),
                Expanded(child: _Rail(active: true)),
                _Station(label: 'التشطيب', state: 'next'),
                Expanded(child: _Rail(active: false)),
                _Station(label: 'التسليم', state: 'next'),
              ],
            ),
          ),
          // ملاحظة الورشة: نص كبير مقروء مع علامة اقتباس.
          Container(
            margin: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.screenPadding,
              AppSpace.s12,
              AppSpace.screenPadding,
              0,
            ),
            padding: const EdgeInsets.all(AppSpace.s14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.format_quote_rounded,
                      size: AppIconSize.lg,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSpace.s6),
                    Text(
                      'ملاحظة الورشة',
                      style: text.caption.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s6),
                Text(
                  'قص الخشب وتركيب الهيكل جوه الورشة، والدهان الأول خلص',
                  style: text.body.copyWith(color: AppColors.body, height: 1.8),
                ),
              ],
            ),
          ),
          // التواريخ: بدأت / المتوقع.
          Container(
            margin: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.screenPadding,
              AppSpace.s12,
              AppSpace.screenPadding,
              0,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s14,
              vertical: AppSpace.s12,
            ),
            decoration: BoxDecoration(
              color: AppColors.cardTop,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _DateCell(label: 'بدأت', value: '٢٢ ديسمبر ٢٠٢٦'),
                ),
                Container(width: 1, height: 32, color: AppColors.hairline),
                Expanded(
                  child: _DateCell(
                    label: 'المتوقع',
                    value: '٥ يناير ٢٠٢٧',
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ),
          // شريط مصغّرات: العميل يشوف إن فيه صور تانية ويضغط عليها.
          const SizedBox(height: AppSpace.s14),
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpace.screenPadding,
            ),
            child: Text(
              'صور المرحلة',
              style: text.caption.copyWith(color: AppColors.muted),
            ),
          ),
          const SizedBox(height: AppSpace.s6),
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.screenPadding,
              ),
              itemCount: urls.length,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpace.s6),
              itemBuilder: (_, i) => ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.row),
                child: SizedBox(width: 64, height: 64, child: _img(urls[i])),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s14),
          Container(
            margin: const EdgeInsets.symmetric(
              horizontal: AppSpace.screenPadding,
            ),
            padding: const EdgeInsets.all(AppSpace.s12),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.border2),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.update,
                  size: AppIconSize.md,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: Text(
                    'آخر تحديث من الورشة النهاردة · الصور بتتحدّث أول ما تنزل',
                    style: text.caption.copyWith(color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.screenPadding,
            AppSpace.s8,
            AppSpace.screenPadding,
            AppSpace.s12,
          ),
          child: SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: () {},
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button),
                ),
              ),
              icon: const Icon(
                Icons.chat_bubble_outline,
                size: AppIconSize.md,
                color: AppColors.onDarkSoft,
              ),
              label: Text(
                'افتح محادثة الفني',
                style: text.sectionTitle.copyWith(color: AppColors.onDarkSoft),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.heading.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s6),
          child: Icon(icon, size: AppIconSize.lg, color: AppColors.onDarkSoft),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.bg, required this.fg});
  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppText.of(context).caption.copyWith(color: fg),
      ),
    );
  }
}

class _Station extends StatelessWidget {
  const _Station({required this.label, required this.state});
  final String label;
  final String state;

  @override
  Widget build(BuildContext context) {
    final now = state == 'now';
    return Column(
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: now ? AppColors.primary : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: now ? AppColors.primary : AppColors.stepTrack,
              width: 2,
            ),
          ),
          child: now
              ? const Icon(Icons.circle, size: 6, color: AppColors.onPrimary)
              : null,
        ),
        const SizedBox(height: AppSpace.s4),
        Text(
          label,
          style: AppText.of(
            context,
          ).caption.copyWith(color: now ? AppColors.heading : AppColors.muted),
        ),
      ],
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 2,
      margin: const EdgeInsets.only(bottom: AppSpace.s16),
      color: active ? AppColors.primary : AppColors.stepTrack,
    );
  }
}

class _DateCell extends StatelessWidget {
  const _DateCell({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });
  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(label, style: text.caption.copyWith(color: AppColors.muted)),
        const SizedBox(height: AppSpace.s2),
        Text(value, style: text.body.copyWith(color: AppColors.heading)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// الاتجاه ج: «الخط الزمني»
// ---------------------------------------------------------------------------
class _TimelineStagePage extends StatelessWidget {
  const _TimelineStagePage();

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Scaffold(
      backgroundColor: AppColors.page,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.screenPadding,
            AppSpace.s12,
            AppSpace.screenPadding,
            AppSpace.s32,
          ),
          children: [
            Row(
              children: [
                _RoundIconButtonLight(icon: Icons.arrow_forward, onTap: () {}),
                const Spacer(),
                Text(
                  'OM-001170',
                  style: text.caption.copyWith(color: AppColors.muted),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s14),
            Text(
              'مسار التنفيذ',
              style: text.caption.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: AppSpace.s2),
            Text(
              'التصنيع',
              style: text.pageTitle.copyWith(color: AppColors.heading),
            ),
            const SizedBox(height: AppSpace.s4),
            Text(
              'شغالة دلوقتي · بدأت ٢٢ ديسمبر ٢٠٢٦',
              style: text.caption.copyWith(color: AppColors.warm),
            ),
            const SizedBox(height: AppSpace.s20),
            // العمود الزمني: كل محطة ليها تاريخها على اليمين، والحالية مفتوحة.
            _TimelineNode(
              date: '٢٢ ديسمبر',
              title: 'التصنيع',
              state: 'now',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.row),
                            child: _img('https://example.com/a.jpg'),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.s6),
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.row),
                            child: _img('https://example.com/b.jpg'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s6),
                  Row(
                    children: [
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.row),
                            child: _img('https://example.com/c.jpg'),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.s6),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.cardTop,
                            borderRadius: BorderRadius.circular(AppRadius.row),
                          ),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Center(
                              child: Text(
                                '+٢',
                                style: text.sectionTitle.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s10),
                  Text(
                    'قص الخشب وتركيب الهيكل جوه الورشة، والدهان الأول خلص',
                    style: text.body.copyWith(
                      color: AppColors.body,
                      height: 1.8,
                    ),
                  ),
                ],
              ),
            ),
            _TimelineNode(date: '٥ يناير', title: 'التشطيب', state: 'next'),
            _TimelineNode(
              date: '٢١ يناير',
              title: 'التسليم',
              state: 'next',
              last: true,
            ),
            const SizedBox(height: AppSpace.s12),
            OutlinedButton.icon(
              onPressed: () {},
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                side: const BorderSide(color: AppColors.hairline),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button),
                ),
              ),
              icon: const Icon(
                Icons.chat_bubble_outline,
                size: AppIconSize.md,
                color: AppColors.primary,
              ),
              label: Text(
                'افتح محادثة الفني',
                style: text.body.copyWith(color: AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundIconButtonLight extends StatelessWidget {
  const _RoundIconButtonLight({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s6),
          child: Icon(icon, size: AppIconSize.lg, color: AppColors.heading),
        ),
      ),
    );
  }
}

class _TimelineNode extends StatelessWidget {
  const _TimelineNode({
    required this.date,
    required this.title,
    required this.state,
    this.child,
    this.last = false,
  });

  final String date;
  final String title;
  final String state;
  final Widget? child;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final now = state == 'now';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 64,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpace.s2),
              child: Text(
                date,
                textAlign: TextAlign.end,
                style: text.caption.copyWith(
                  color: now ? AppColors.primary : AppColors.muted,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s10),
          Column(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: now ? AppColors.primary : AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: now ? AppColors.primary : AppColors.stepTrack,
                    width: 2,
                  ),
                ),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    color: now ? AppColors.primary : AppColors.stepTrack,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : AppSpace.s18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: text.sectionTitle.copyWith(
                      color: now ? AppColors.heading : AppColors.muted,
                    ),
                  ),
                  if (child != null) ...[
                    const SizedBox(height: AppSpace.s8),
                    child!,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
    await loadAppFonts();
    HttpOverrides.global = _TestImages();
    await _decodeFixtures();
  });

  Future<void> shot(
    WidgetTester tester,
    Widget child,
    String name, {
    Size size = const Size(390, 844),
  }) async {
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(_wrap(child, size: size));
    // الشاشة الحقيقية فيها صورة بتفضل تحمّل في التست، فبنعمل كام فريم
    // ثابتين بدل pumpAndSettle اللي بيستنى أي أنيميشن يخلص.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/$name.png'),
    );
  }

  testWidgets('اتجاه أ — الرحلة', (tester) async {
    await shot(
      tester,
      const StageDetailScreen(requestId: 'r1', stageKey: 'manufacturing'),
      'dir_a_journey_390',
    );
  });

  testWidgets('اتجاه ب — الألبوم', (tester) async {
    await shot(tester, const _AlbumStagePage(), 'dir_b_album_390');
  });

  testWidgets('اتجاه ج — الخط الزمني', (tester) async {
    await shot(tester, const _TimelineStagePage(), 'dir_c_timeline_390');
  });

  testWidgets('اتجاه ب — تابلت', (tester) async {
    await shot(
      tester,
      const _AlbumStagePage(),
      'dir_b_album_tablet',
      size: const Size(834, 1112),
    );
  });
}

class _TestImages extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeClient();
}

class _FakeClient implements HttpClient {
  static final Uint8List _png = Uint8List.fromList(<int>[
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
    0x00,
    0x00,
    0x00,
    0x0D,
    0x49,
    0x48,
    0x44,
    0x52,
    0x00,
    0x00,
    0x00,
    0x01,
    0x00,
    0x00,
    0x00,
    0x01,
    0x08,
    0x06,
    0x00,
    0x00,
    0x00,
    0x1F,
    0x15,
    0xC4,
    0x89,
    0x00,
    0x00,
    0x00,
    0x0D,
    0x49,
    0x44,
    0x41,
    0x54,
    0x78,
    0x9C,
    0x63,
    0xB8,
    0x7A,
    0xF5,
    0x2A,
    0x00,
    0x03,
    0x04,
    0x02,
    0x00,
    0xB1,
    0xC4,
    0x2F,
    0x1A,
    0x00,
    0x00,
    0x00,
    0x00,
    0x49,
    0x45,
    0x4E,
    0x44,
    0xAE,
    0x42,
    0x60,
    0x82,
  ]);

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeRequest(_png);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeRequest implements HttpClientRequest {
  _FakeRequest(this.bytes);
  final Uint8List bytes;
  @override
  final HttpHeaders headers = _FakeHeaders();
  @override
  Future<HttpClientResponse> close() async => _FakeResponse(bytes);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeResponse implements HttpClientResponse {
  _FakeResponse(this.bytes);
  final Uint8List bytes;
  @override
  final HttpHeaders headers = _FakeHeaders();
  @override
  bool get isRedirect => false;
  @override
  bool get persistentConnection => false;
  @override
  String get reasonPhrase => 'OK';
  @override
  List<RedirectInfo> get redirects => const <RedirectInfo>[];
  @override
  int get statusCode => 200;
  @override
  int get contentLength => bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable(<List<int>>[bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
