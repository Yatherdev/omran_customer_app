/// زرار «شارك طلبك PDF» في «استلمنا طلبك».
///
/// بيجهّز ورقة الطلب (A4) من بيانات الطلب الحقيقية، وبعدين يفتح شيت المشاركة
/// بتاع الموبايل نفسه بالملف — مش شيت من عندنا.
library;

import 'dart:async';
import 'dart:io';
import 'dart:ui' show Rect;
import 'dart:typed_data';

import 'package:flutter/widgets.dart'
    show AppLifecycleState, VoidCallback, WidgetsBinding, WidgetsBindingObserver;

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

/// قفل واحد لكل التطبيق: الورقة بتتبني مرة واحدة بس، ومهما اتنده عليها
/// مرتين ورا بعض (دوسة سريعة أو شاشتين مفتوحين) الشيت بيفتح مرة واحدة.
///
/// القفل مابيتفتحش أول ما `share` يرجّع: أندرويد بيرجّع فوراً والشيت لسه
/// مفتوح، فالدوسة التانية كانت بتعمل share تاني بنفس الملف. القفل بيفضل
/// مقفول لحد ما التطبيق يرجع للمقدمة بعد الشيت، أو لحد ما المدة دي تخلص.
bool _sharing = false;
const Duration _shareHold = Duration(seconds: 10);

/// ورقة كل طلب بتتبني مرة واحدة وتتعاد: مفيش بناء PDF جديد مع كل دوسة.
final Map<String, File> _pdfCache = <String, File>{};

/// بيفضل مستني لحد ما الشيت يتقفل (التطبيق يرجع للمقدمة) أو تخلص المدة.
Future<void> _holdWhileSheetOpen(ShareResult result) async {
  if (result.status != ShareResultStatus.unavailable) return;
  final done = Completer<void>();
  final started = DateTime.now();
  final observer = _ResumeObserver(() {
    if (!done.isCompleted) done.complete();
  }, started);
  WidgetsBinding.instance.addObserver(observer);
  final timer = Timer(_shareHold, () {
    if (!done.isCompleted) done.complete();
  });
  try {
    await done.future;
  } finally {
    timer.cancel();
    WidgetsBinding.instance.removeObserver(observer);
  }
}

/// الشيت بيقفل لما التطبيق يرجع للمقدمة، بشرط يكون عدّى وقت كفاية عشان
/// الرجوع ده يبقى رجوع من الشيت مش نفس اللحظة اللي فتحناه فيها.
class _ResumeObserver with WidgetsBindingObserver {
  _ResumeObserver(this.onResume, this.started);

  final VoidCallback onResume;
  final DateTime started;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (DateTime.now().difference(started) < const Duration(seconds: 1)) return;
    onResume();
  }
}

/// بيبني الورقة ويفتح شيت المشاركة. بيرمي لو حصل خطأ — اللي بينادي بيعرض
/// الرسالة.
Future<void> shareOrderPdf({
  required RequestRepository repo,
  required CatalogRepository catalog,
  required String requestId,
  required AppLocalizations l10n,
}) async {
  if (_sharing) return;
  _sharing = true;
  try {
    await _shareOnce(
      repo: repo,
      catalog: catalog,
      requestId: requestId,
      l10n: l10n,
    );
  } finally {
    _sharing = false;
  }
}

Future<void> _shareOnce({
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

  final cached = _pdfCache[requestId];
  File file;
  if (cached != null && await cached.exists()) {
    file = cached;
  } else {
    final dir = await getTemporaryDirectory();
    final safeNumber =
        sheet.orderNumber.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '');
    file = File(
      '${dir.path}/omran-${safeNumber.isEmpty ? orderRef(requestId) : safeNumber}.pdf',
    );
    await file.writeAsBytes(bytes);
    _pdfCache[requestId] = file;
  }

  final result = await SharePlus.instance.share(
    ShareParams(
      files: <XFile>[XFile(file.path)],
      subject: l10n.orderPdfRequestLine(sheet.orderNumber),
      // على iPad شيت المشاركة محتاج نقطة ارتكاز، وإلا بيقع.
      sharePositionOrigin: const Rect.fromLTWH(0, 0, 1, 1),
    ),
  );
  await _holdWhileSheetOpen(result);
}
