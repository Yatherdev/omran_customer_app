/// زرار «شارك طلبك PDF» في «استلمنا طلبك».
///
/// بيجهّز ورقة الطلب (A4) من بيانات الطلب الحقيقية، وبعدين يفتح شيت المشاركة
/// بتاع الموبايل نفسه بالملف — مش شيت من عندنا.
library;

import 'dart:io';
import 'dart:ui' show Rect;
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/error_log.dart';
import '../../../core/formatters.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/order_pdf.dart';
import '../../../data/request_repository.dart';
import '../../../data/share_sheet.dart';
import '../../../l10n/app_localizations.dart';
import '../requests/detail/request_overview.dart' show levelLabelFor;
import 'request_sheet_questions.dart';



/// عدد الصور اللي بتتنزّل مع بعض في وقت واحد.
const int _kImageDownloads = 3;

/// بيبني الورقة ويفتح شيت المشاركة. بيرمي لو حصل خطأ — اللي بينادي بيعرض
/// الرسالة.
Future<void> shareOrderPdf({
  required RequestRepository repo,
  required CatalogRepository catalog,
  required String requestId,
  required AppLocalizations l10n,
}) async {
  final request = await repo.fetchRequest(requestId);

  // كل جزء بيتقرا لوحده: فشل جزء مش بيمنع الورقة.
  var roomRows = const <Map<String, dynamic>>[];
  var fieldRows = const <Map<String, dynamic>>[];
  var photos = const <RequestPhoto>[];
  try {
    roomRows = await repo.fetchRoomRows(requestId);
  } catch (e) {
    logError('order_share.rooms', e);
  }
  try {
    fieldRows = await repo.fetchFieldValues(requestId);
  } catch (e) {
    logError('order_share.fields', e);
  }
  try {
    photos = await repo.fetchPhotos(requestId);
  } catch (e) {
    logError('order_share.photos', e);
  }

  final isArabic = AppFormats.of(l10n.localeName).isArabic;
  final sheet = buildShareSheet(
    requestId: requestId,
    orderNumber: (request?['order_number'] as String?) ?? '',
    roomRows: roomRows,
    fieldRows: fieldRows,
    photos: photos,
    requestPayload: request,
    roomNameFallback: (i) =>
        isArabic ? 'أوضة ${i + 1}' : l10n.shareRoomFallback(i + 1),
    requestNameFallback: isArabic ? 'طلبك' : l10n.shareRequestFallback,
  );

  // الصور بتتنزّل ٣ في المرة بدل واحدة ورا التانية، عشان الورقة تطلع أسرع
  // من غير ما الحمل على الشبكة يتضاعف: نفس الصور، بنفس الترتيب، ونفس الحد.
  final paths = <String>[
    for (final room in sheet.rooms)
      for (final photo in room.photos) photo.storagePath,
  ];
  final images = <String, Uint8List>{};
  var loaded = 0;
  var next = 0;
  while (loaded < maxOrderPdfPhotos && next < paths.length) {
    final batch = paths.sublist(
      next,
      next + _kImageDownloads > paths.length
          ? paths.length
          : next + _kImageDownloads,
    );
    next += batch.length;
    final fetched = await Future.wait(<Future<Uint8List?>>[
      for (final path in batch)
        catalog.downloadBytes('request-media', path),
    ]);
    // الترتيب محفوظ: بنحسب اللي وصل بالترتيب اللي طلبناه بيه.
    for (var i = 0; i < batch.length && loaded < maxOrderPdfPhotos; i++) {
      final bytes = fetched[i];
      if (bytes == null) continue;
      images[batch[i]] = bytes;
      loaded++;
    }
  }

  final formats = AppFormats.of(l10n.localeName);

  // الورقة بتعرض كل أسئلة الرحلة لكل أوضة، واللي العميل اختاره معلَّم.
  final specs = <PdfRoomSpec>[
    for (final room in sheet.rooms)
      requestSheetRoom(
        l10n: l10n,
        formats: formats,
        isArabic: isArabic,
        room: room,
        roomNameAr: room.name,
      ),
  ];

  final bytes = await buildOrderPdf(
    sheet: sheet,
    images: images,
    l10n: l10n,
    // ورقة المرجع هي اللي اتعتمدت: إطار وكروت وورقة إجابات وورقة صور لكل أوضة.
    direction: OrderPdfDirection.reference,
    specs: specs,
    project: requestSheetProject(
      l10n: l10n,
      formats: formats,
      isArabic: isArabic,
      sheet: sheet,
    ),
    customerName: (request?['customer_name'] as String?) ?? '',
    materials: levelLabelFor(l10n, request?['level']),
  );

  final dir = await getTemporaryDirectory();
  final safeNumber = sheet.orderNumber.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '');
  final file = File('${dir.path}/omran-${safeNumber.isEmpty ? orderRef(requestId) : safeNumber}.pdf');
  await file.writeAsBytes(bytes);

  await SharePlus.instance.share(
    ShareParams(
      files: <XFile>[XFile(file.path)],
      subject: l10n.orderPdfRequestLine(sheet.orderNumber),
      // على iPad شيت المشاركة محتاج نقطة ارتكاز، وإلا بيقع.
      sharePositionOrigin: const Rect.fromLTWH(0, 0, 1, 1),
    ),
  );
}
