import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../core/error_log.dart';
import '../../../data/payment_repository.dart';
import '../../../data/quote_repository.dart';
import 'quote_confirm_sheet.dart';
import 'quote_document.dart';
import 'quote_shared.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';

// S1: عرض السعر — the customer's quote screen.
//
// It renders ONE thing: [QuoteDocument]. The PDF is the same widget,
// rasterised. There is no second layout to drift from.

class QuoteViewData {
  const QuoteViewData({
    required this.doc,
    required this.snapshot,
    required this.index,
    required this.count,
  });

  final QuoteDocumentData doc;

  /// Same payload, in the shape the existing confirmation sheet expects.
  final QuoteSnapshot snapshot;

  /// «٢ من ٢» — this offer's position among the order's issued offers.
  final int index;
  final int count;
}

final quoteViewProvider =
    FutureProvider.family<QuoteViewData, String>((ref, versionId) async {
  final view =
      await ref.watch(quoteRepositoryProvider).fetchQuoteView(versionId);
  final raw = view.raw;

  // The سجل: every issued offer of the same order, newest first.
  final history = view.history;

  final doc =
      QuoteDocumentData.fromApi(raw, history, issuerName: view.issuer);

  // Position among the order's issued OFFERS, in the same order the offers
  // list shows them (newest first, one row per quote, drafts never counted).
  final historyRows = [
    for (final h in history)
      QuoteHistoryRow.fromJson(Map<String, dynamic>.from(h as Map)),
  ];
  final offers = offersOf(historyRows);
  String? thisOffer;
  for (final row in historyRows) {
    if (row.versionId == versionId) {
      thisOffer = row.quoteId;
      break;
    }
  }
  var pos = thisOffer == null
      ? -1
      : offers.indexWhere((o) => o.quoteId == thisOffer);
  if (pos < 0) pos = offers.indexWhere((o) => o.versionId == versionId);
  final index = pos < 0 ? 1 : pos + 1;
  final count = offers.isEmpty ? 1 : offers.length;

  return QuoteViewData(
    doc: doc,
    snapshot: PaymentRepository.snapshotFromJson(raw),
    index: index,
    count: count,
  );
});

class QuoteViewScreen extends ConsumerStatefulWidget {
  const QuoteViewScreen({super.key, required this.versionId});

  final String versionId;

  @override
  ConsumerState<QuoteViewScreen> createState() => _QuoteViewScreenState();
}

class _QuoteViewScreenState extends ConsumerState<QuoteViewScreen> {
  final _exportKey = GlobalKey();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(quoteViewProvider(widget.versionId));
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onDarkSoft,
        elevation: 0,
        title: const Text('عرض السعر'),
        centerTitle: true,
        leading: IconButton(
          tooltip: 'اقفل',
          icon: const Icon(Icons.close, size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        actions: [
          if (async.hasValue && async.value!.count > 1)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.quietLine),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${quoteNumAr(async.value!.index)} من ${quoteNumAr(async.value!.count)}',
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(11),
                      color: AppColors.onDarkSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => QuoteErrorView(
          onRetry: () => ref.invalidate(quoteViewProvider(widget.versionId)),
        ),
        data: (data) => Column(
          children: [
            _validityStrip(data),
            if (data.doc.history.any((h) => !h.isCurrent) &&
                !data.doc.isApproved)
              _newerVersionBanner(data),
            Expanded(
              child: LayoutBuilder(
                builder: (ctx, c) => SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: _fitWidth(data.doc, c.maxWidth - 24),
                ),
              ),
            ),
            _actionPanel(data),
          ],
        ),
      ),
    );
  }

  /// سطر بيقول للعميل إن فيه نسخة أحدث، ويفتحه على مقارنة النسخ.
  Widget _newerVersionBanner(QuoteViewData data) {
    return Material(
      color: AppColors.cardTop,
      child: InkWell(
        onTap: () => context.push(
          '/request/${data.snapshot.requestId}/versions',
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            children: [
              const Icon(Icons.info_outline, size: 14, color: AppColors.accent),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'فيه نسخة أحدث — اضغط تشوفها',
                  style: TextStyle(
                    fontFamily: AppText.sans,
                    fontSize: context.sizes.f(11),
                    fontWeight: FontWeight.w700,
                    color: AppColors.heading,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, size: 16, color: AppColors.accent),
            ],
          ),
        ),
      ),
    );
  }

  /// The strip under the app bar: offer number + valid-until.
  Widget _validityStrip(QuoteViewData data) {
    final d = data.doc;
    return Container(
      color: AppColors.cardTop,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          Directionality(textDirection: TextDirection.ltr, child:
            Text(
              'عرض ${quoteOfferNoAr(d.offerNumber)}',
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(11),
                fontWeight: FontWeight.w700,
                color: AppColors.heading,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // مرن: على ٣٢٠ الشاشة التاريخ بينزل سطر بدل ما يعمل overflow.
          Flexible(
            child: Text(
              d.validUntil == null
                  ? '—'
                  : 'الصلاحية حتى ${quoteDateFromIsoAr(d.validUntil)}',
              textAlign: TextAlign.end,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(11),
                color: d.isExpired ? AppColors.deepError : AppColors.quietText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The A4 sheet, scaled to the phone's width. Same widget, same pixels.
  Widget _fitWidth(QuoteDocumentData doc, double maxWidth) {
    const designWidth = 358.0;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.sheetBorder),
      ),
      child: FittedBox(
        fit: BoxFit.fitWidth,
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: designWidth,
          child: QuoteDocument(data: doc),
        ),
      ),
    );
  }

  // actions

  Widget _actionPanel(QuoteViewData data) {
    final d = data.doc;
    final others = [
      for (var i = 1; i <= data.count; i++)
        if (i != data.index) quoteNumAr(i),
    ];

    final (String? note, Color noteColor) = switch (d) {
      _ when d.isApproved => ('العرض ده معتمد.', AppColors.deepSuccess),
      _ when d.isCancelled => ('العرض ده ملغي. شوف العروض التانية في الطلب.', AppColors.deepError),
      _ when d.isExpired => ('انتهت صلاحية العرض. اطلب عرض جديد.', AppColors.deepError),
      _ => (null, AppColors.quietText),
    };

    final canApprove = !d.isApproved && !d.isCancelled && !d.isExpired;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (data.count > 1)
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.brandOrange,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'فيه ${quoteNumAr(data.count)} عروض لك — ده العرض رقم ${quoteNumAr(data.index)}',
                        style: TextStyle(
                          fontFamily: AppText.sans,
                          fontSize: context.sizes.f(13),
                          fontWeight: FontWeight.w700,
                          color: AppColors.heading,
                        ),
                      ),
                    ),
                  ],
                ),
              if (data.count > 1) const SizedBox(height: 6),
              Text(
                data.count > 1
                    ? 'الموافقة على رقم ${quoteNumAr(data.index)} تُلغي ${others.join(' و')} · مفيش اعتماد بعد انتهاء الصلاحية'
                    : 'مفيش اعتماد بعد انتهاء الصلاحية',
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(11),
                  height: 1.7,
                  color: AppColors.quietText,
                ),
              ),
              Text(
                'الاعتماد بختم وتاريخ واسمك · مفيش تعديل بعد الإرسال',
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(11),
                  height: 1.7,
                  color: AppColors.quietText,
                ),
              ),
              if (note != null) ...[
                const SizedBox(height: 8),
                Text(
                  note,
                  style: TextStyle(
                    fontFamily: AppText.sans,
                    fontSize: context.sizes.f(11.5),
                    fontWeight: FontWeight.w700,
                    color: noteColor,
                  ),
                ),
              ],
              if (!d.isApproved && !d.isCancelled) ...[
                const SizedBox(height: 2),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => context.push(
                      d.isExpired
                          ? '/quote/${widget.versionId}/expired'
                          : '/quote/${widget.versionId}/change',
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      minimumSize: const Size(0, 34),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      d.isExpired
                          ? 'العرض انتهى — اطلب عرض محدّث'
                          : 'مش مناسب؟ اطلب تعديل',
                      style: TextStyle(
                        fontFamily: AppText.sans,
                        fontSize: context.sizes.f(11.5),
                        fontWeight: FontWeight.w700,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _Button(
                      label: 'اعتماد العرض رقم ${quoteNumAr(data.index)}',
                      filled: true,
                      onTap: canApprove ? () => _openConfirm(data) : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: _Button(
                      label: 'نزّل PDF',
                      icon: Icons.download,
                      filled: false,
                      onTap: _busy ? null : () => _exportPdf(data.doc),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Approval goes through the one existing path: the confirmation sheet,
  /// which calls submit_order (accepts, cancels the siblings, creates the
  /// deposit) and then opens the payment method screen.
  Future<void> _openConfirm(QuoteViewData data) async {
    final result = await showModalBottomSheet<SubmitOrderResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuoteConfirmSheet(
        snapshot: data.snapshot,
        repository: ref.read(paymentRepositoryProvider),
      ),
    );
    if (result == null || !mounted) return;
    ref.invalidate(quoteViewProvider(widget.versionId));
    // الموافقة بتعدّي على شاشة «تم اعتماد عرضك» الأول، وهي اللي بتكمّل
    // على شاشة طريقة الدفع.
    context.pushReplacement(
      '/quote/${widget.versionId}/approved',
      extra: result,
    );
  }

  // export

  Future<ui.Image> _renderSheet(QuoteDocumentData doc, double pixelRatio) async {
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -10000,
        top: 0,
        child: Directionality(
          textDirection: ui.TextDirection.rtl,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              devicePixelRatio: 1,
              textScaler: TextScaler.noScaling,
              padding: EdgeInsets.zero,
            ),
            child: Theme(
              data: buildAppTheme(
                const Sizes(
                  width: 390,
                  height: 844,
                  scale: 1,
                  textScale: 1,
                ),
              ),
              // Material is load-bearing: without it every Text inherits the
              // red/yellow error style and the PDF prints yellow double
              // underlines under the whole document.
              child: Material(
                color: AppColors.surface,
                child: Builder(
                  builder: (ctx) => RepaintBoundary(
                    key: _exportKey,
                    // عرض محتوى A4 (٥٩٥ − هامشين ٢٠مم): الرسم بيطلع بعرض
                    // الصفحة مش بعرض الموبايل، فمفيش نص بيتقص.
                    child: SizedBox(
                      width: _pdfContentWidth,
                      child: QuoteDocument(data: doc),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _exportKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final ratio = math.min(pixelRatio, 16384 / boundary.size.height);
      return boundary.toImage(pixelRatio: ratio);
    } finally {
      entry.remove();
    }
  }

  /// عرض محتوى صفحة A4 بعد هوامش ٢٠مم (٥٩٥٫٢٨ − ٢×٥٦٫٧).
  static const double _pdfContentWidth = 482;

  /// ارتفاع محتوى A4 بعد نفس الهوامش.
  static const double _pdfContentHeight = 728;

  Future<void> _exportPdf(QuoteDocumentData doc) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final image = await _renderSheet(doc, 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) throw StateError('encode failed');

      final codec =
          await ui.instantiateImageCodec(byteData.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      final src = frame.image;

      // كل صفحة: هوامش ٢٠مم حقيقية، والمحتوى بيتقطع على ارتفاع المحتوى بس.
      const marginPt = 56.7;
      final scale = _pdfContentWidth / src.width;
      final bandSrcH = _pdfContentHeight / scale;
      final totalH = src.height.toDouble();

      // نقط القطع: أقرب سطر فاضي حوالين حد الصفحة، عشان مفيش سطر نص يتقطع
      // بين صفحتين.
      final raw = await src.toByteData(format: ui.ImageByteFormat.rawRgba);
      final px = raw!.buffer.asUint8List();
      final w = src.width;
      bool blankRow(int row) {
        final base = row * w * 4;
        for (var x = 0; x < w; x += 3) {
          final i = base + x * 4;
          if (px[i] < 200 || px[i + 1] < 200 || px[i + 2] < 200) return false;
        }
        return true;
      }

      double cutFrom(double start, double want) {
        final end = math.min(start + want, totalH);
        for (var d = 0; d < 60; d++) {
          for (final cand in <double>[end - d, end + d]) {
            final r = cand.round();
            if (r > start + 40 && r < totalH && blankRow(r)) return cand;
          }
        }
        return end;
      }

      final doc0 = pw.Document();
      var y = 0.0;
      while (y < totalH) {
        final cut = cutFrom(y, bandSrcH);
        final h = math.min(cut - y, totalH - y);
        final band = await _cutBand(src, y.toInt(), h.ceil());
        final bandPng = await band.toByteData(format: ui.ImageByteFormat.png);
        band.dispose();
        if (bandPng == null) throw StateError('band encode failed');
        doc0.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(marginPt),
            build: (_) => pw.Image(
              pw.MemoryImage(bandPng.buffer.asUint8List()),
              width: _pdfContentWidth,
              fit: pw.BoxFit.fitWidth,
              alignment: pw.Alignment.topCenter,
            ),
          ),
        );
        // آخر شريط رفيع بيتضم للصفحة اللي قبله بدل صفحة زيادة.
        if (totalH - cut < 80) break;
        y = cut;
      }
      src.dispose();

      final bytes = await doc0.save();
      final dir = await getTemporaryDirectory();
      final safe = quoteOfferNoAr(doc.offerNumber)
          .replaceAll(RegExp(r'[^0-9A-Za-z-]'), '');
      final file = File('${dir.path}/omran-quote-$safe.pdf');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], subject: 'عرض السعر'),
      );
    } catch (e) {
      logError('quote_view_screen._exportPdf', e);
      if (mounted) showOmranToast(context, 'مش قادرين نجهّز ملف الـ PDF، جرّب تاني.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<ui.Image> _cutBand(ui.Image src, int top, int height) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImageRect(
      src,
      Rect.fromLTWH(0, top.toDouble(), src.width.toDouble(), height.toDouble()),
      Rect.fromLTWH(0, 0, src.width.toDouble(), height.toDouble()),
      Paint(),
    );
    final picture = recorder.endRecording();
    return picture.toImage(src.width, height);
  }
}

// small local button

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.filled,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool filled;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final bg = filled
        ? (enabled ? AppColors.primary : AppColors.cardTop)
        : (enabled ? AppColors.surface : AppColors.cardTop);
    final fg = filled
        ? (enabled ? AppColors.onDarkSoft : AppColors.quieterText)
        : (enabled ? AppColors.heading : AppColors.quieterText);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: filled ? null : Border.all(color: AppColors.quietLine),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppText.sans,
                    fontSize: context.sizes.f(12.5),
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
