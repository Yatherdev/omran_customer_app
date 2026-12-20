// شارك طلبك
// One A4 page that grows with the order, generated on device. No name, no
// phone, no address, no price, no internal notes.
//
// الورقة بتتبني من البيانات الحقيقية: صفوف الأوض (request_rooms)، والمقاسات
// (request_field_values)، وصور الطلب وملاحظات كل صورة. قبل كده كانت بتقرا
// requests.fields — عمود مش موجود — فكانت بتطلع «—» و«٠ اختيار» من غير صور
// ولا ملاحظات. المنطق نفسه في data/share_sheet.dart ومختبَر لوحده.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../data/share_sheet.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_flow_scaffold.dart';
import 'journey_steps.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_paper_mock.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../core/formatters.dart';
import '../../../widgets/omran_dialogs.dart';

/// أقصى عدد صور في الورقة — الورقة بتزيد، بس مش بلا نهاية.
const int _maxPdfPhotos = 24;

class ShareScreen extends ConsumerStatefulWidget {
  const ShareScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends ConsumerState<ShareScreen> {
  Map<String, dynamic>? _request;
  ShareSheet? _sheet;
  bool _loading = true;
  bool _generating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = ref.read(requestRepositoryProvider);
      final request = await repo.fetchRequest(widget.requestId);
      // كل جزء بيتقرا لوحده: فشل جزء مش بيفرّغ الورقة كلها.
      List<Map<String, dynamic>> roomRows = const <Map<String, dynamic>>[];
      List<Map<String, dynamic>> fieldRows = const <Map<String, dynamic>>[];
      List<RequestPhoto> photos = const <RequestPhoto>[];
      try {
        roomRows = await repo.fetchRoomRows(widget.requestId);
      } catch (e) {
        logError('share_screen._load.rooms', e);
      }
      try {
        fieldRows = await repo.fetchFieldValues(widget.requestId);
      } catch (e) {
        logError('share_screen._load.fields', e);
      }
      try {
        photos = await repo.fetchPhotos(widget.requestId);
      } catch (e) {
        logError('share_screen._load.photos', e);
      }
      final sheet = buildShareSheet(
        requestId: widget.requestId,
        orderNumber: (request?['order_number'] as String?) ?? '',
        roomRows: roomRows,
        fieldRows: fieldRows,
        photos: photos,
        requestPayload: request,
      );
      if (!mounted) return;
      setState(() {
        _request = request;
        _sheet = sheet;
        _loading = false;
      });
    } catch (e) {
      logError('share_screen._load', e);
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل طلبك، جرّب تاني.';
        });
      }
    }
  }

  ShareSheet get _data =>
      _sheet ??
      buildShareSheet(
        requestId: widget.requestId,
        orderNumber: '',
        roomRows: const <Map<String, dynamic>>[],
        fieldRows: const <Map<String, dynamic>>[],
        photos: const <RequestPhoto>[],
        requestPayload: _request,
      );

  String get _orderNumber => _data.orderNumber;

  String get _level => switch (_request?['level']) {
        'economy' => 'اقتصادي',
        'balanced' => 'متوازن',
        'premium' => 'فاخر',
        'recommend' => 'رشّح لي الأنسب',
        _ => '—',
      };

  /// أسماء الأوض زي ما هي في الورقة — للمعاينة في الشاشة.
  String get _roomsSummary {
    final names = <String>[
      for (final room in _data.rooms)
        if (room.name.isNotEmpty) room.name,
    ];
    return names.isEmpty ? '—' : names.join(' · ');
  }

  Future<File> _buildPdf() async {
    final sheet = _data;
    final font = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSansArabic-Regular.ttf'));
    final bold = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSansArabic-Bold.ttf'));
    final doc = pw.Document();

    // الصور: بايتاتها من الـstorage. أي صورة تفشل بتتشال من الورقة من
    // غير ما توقف الورقة كلها.
    final images = <String, pw.MemoryImage>{};
    var loaded = 0;
    final catalog = ref.read(catalogRepositoryProvider);
    for (final room in sheet.rooms) {
      for (final photo in room.photos) {
        if (loaded >= _maxPdfPhotos) break;
        if (images.containsKey(photo.storagePath)) continue;
        final bytes = await catalog.downloadBytes(
          'request-media',
          photo.storagePath,
        );
        if (bytes == null) continue;
        try {
          images[photo.storagePath] = pw.MemoryImage(bytes);
          loaded++;
        } catch (e) {
          logError('share_screen._buildPdf.image', e);
        }
      }
    }

    final body = <pw.Widget>[
      pw.Text('عمران · طلب تصميم',
          style: pw.TextStyle(font: bold, fontSize: 18)),
      pw.SizedBox(height: 4),
      pw.Text('طلب رقم ${sheet.orderNumber}',
          style: pw.TextStyle(font: font, fontSize: 11)),
      pw.Divider(),
      pw.SizedBox(height: 6),
      if (sheet.section.isNotEmpty)
        _row(font, bold, 'القسم', sheet.section),
    ];

    for (var i = 0; i < sheet.rooms.length; i++) {
      final room = sheet.rooms[i];
      body.add(pw.SizedBox(height: 14));
      body.add(
        pw.Text(
          sheet.rooms.length > 1
              ? '${_ordinal(i + 1)} · ${room.name}'
              : room.name,
          style: pw.TextStyle(font: bold, fontSize: 13),
        ),
      );
      if (room.placeReady.isNotEmpty) {
        body.add(_row(font, bold, 'المكان', room.placeReady));
      }
      for (final field in room.fields) {
        body.add(_row(font, bold, field.label, field.valueLabel));
      }
      if (room.notes.trim().isNotEmpty) {
        body.add(pw.SizedBox(height: 6));
        body.add(
          pw.Text('ملاحظاتك: ${room.notes}',
              style: pw.TextStyle(font: font, fontSize: 11)),
        );
      }
      final photos = <pw.Widget>[
        for (final photo in room.photos)
          if (images[photo.storagePath] != null)
            pw.Container(
              width: 82,
              height: 82,
              margin: const pw.EdgeInsets.only(bottom: 6, left: 6),
              child: pw.Image(images[photo.storagePath]!, fit: pw.BoxFit.cover),
            ),
      ];
      if (photos.isNotEmpty) {
        body.add(pw.SizedBox(height: 8));
        body.add(pw.Text('صورك',
            style: pw.TextStyle(font: bold, fontSize: 11)));
        body.add(pw.SizedBox(height: 4));
        body.add(pw.Wrap(spacing: 6, runSpacing: 6, children: photos));
        final notes = <String>[
          for (final photo in room.photos)
            if ((photo.note ?? '').isNotEmpty) photo.note!,
        ];
        if (notes.isNotEmpty) {
          body.add(pw.SizedBox(height: 4));
          body.add(
            pw.Text(notes.join(' · '),
                style: pw.TextStyle(font: font, fontSize: 10)),
          );
        }
      }
    }

    body.add(pw.SizedBox(height: 16));
    body.add(pw.Divider());
    body.add(
      pw.Text(
        'الورقة دي فيها اللي كتبته واختارته ورفعته. مفيش أسعار هنا — العرض '
        'بيطلع بعد المراجعة الفنية.',
        style: pw.TextStyle(font: font, fontSize: 9),
      ),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (ctx) => body,
      ),
    );
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/omran-$_orderNumber.pdf');
    await file.writeAsBytes(await doc.save());
    return file;
  }

  /// سطر واحد في الورقة: الاسم يمين والقيمة شمال — نفس شكل الورقة القديمة.
  pw.Widget _row(pw.Font font, pw.Font bold, String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(font: font, fontSize: 11)),
          pw.Text(value, style: pw.TextStyle(font: bold, fontSize: 11)),
        ],
      ),
    );
  }

  static String _ordinal(int n) {
    const words = <int, String>{
      1: 'الأولى',
      2: 'التانية',
      3: 'التالتة',
      4: 'الرابعة',
      5: 'الخامسة',
      6: 'السادسة',
      7: 'السابعة',
      8: 'التامنة',
    };
    return words[n] ?? arDigits(n);
  }

  Future<void> _download() async {
    setState(() => _generating = true);
    try {
      final file = await _buildPdf();
      await Share.shareXFiles([XFile(file.path)], text: 'طلب رقم $_orderNumber');
    } catch (e) {
      logError('share_screen._download', e);
      if (mounted) setState(() => _error = 'مش قادرين نجهّز الورقة، جرّب تاني.');
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sheet = _sheet;
    return AppFlowScaffold(
      title: 'شارك طلبك',
      steps: emptyJourneyPlan.bar, step: 1, showProgress: false,
      onBack: () => context.pop(),
      busy: _generating,
      banner: _error == null
          ? null
          : OmranBanner(
              message: _error!,
              tone: OmranBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: 'جرّب تاني',
              onAction: () {
                setState(() => _error = null);
                _download();
              },
            ),
      body: _loading
          ? const AppSkeletonList(rows: 3)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // العنوان في البار فوق اسم الشاشة؛ الهيرو بيقول الغرض منها.
                const AppHero(
                  title: 'كده هيبان طلبك للورشة',
                  message: 'الصفحة دي بتجمع طلبك في ورقة واحدة. تقدر تنزّلها PDF، أو تبعتها على واتساب.',
                ),
                const SizedBox(height: AppSpace.x4),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الصفحة دي بتعمل إيه', style: AppType.of(context).bodyStrong),
                      SizedBox(height: AppSpace.x1),
                      Text(
                        'بتاخد اللي كتبته واختارته — الأوض، المقاسات، وملاحظاتك على كل صورة — وتحوّله لورقة واحدة تقدر تحتفظ بيها أو تبعتها.',
                        style: AppType.of(context).caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.blockGap),
                AppCard(
                  onTap: _generating ? null : _download,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('تنزيل PDF', style: AppType.of(context).bodyStrong),
                      SizedBox(height: AppSpace.x1),
                      Text('ورقة على جهازك، صفحة وبتزيد لو الطلب كبير',
                          style: AppType.of(context).caption),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.x4),
                const AppSectionLabel('شكل الورقة'),
                const SizedBox(height: AppSpace.x2),
                AppPaperMock(
                  orderNumber: 'طلب رقم $_orderNumber',
                  sectionName: _roomsSummary,
                  fieldsSummary: sheet == null
                      ? '—'
                      : '${arDigits(sheet.fieldCount)} مقاس مسجل',
                  levelLabel: _level,
                  notesCount: sheet?.photoCount ?? 0,
                ),
                const SizedBox(height: AppSpace.x4),
                const OmranBanner(
                  message: 'مفيش أسماء على الورقة. فيها الطلب نفسه ورقمه، وبس.',
                  tone: OmranBannerTone.info,
                  iconPaths: OmranIcons.lock,
                ),
              ],
            ),
      secondary: AppButtonSecondary(label: 'رجوع', onPressed: () => context.pop()),
    );
  }
}
