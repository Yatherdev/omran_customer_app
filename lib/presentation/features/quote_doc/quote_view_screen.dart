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
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/error_log.dart';
import '../../../data/payment_repository.dart';
import '../../widgets/overlays.dart';
import 'quote_confirm_sheet.dart';
import 'quote_document.dart';
import 'quote_palette.dart';
import 'quote_shared.dart';
import '../../../core/theme/theme.dart';

// ---------------------------------------------------------------------------
// S1: عرض السعر — the customer's quote screen.
//
// It renders ONE thing: [QuoteDocument]. The PDF is the same widget,
// rasterised. There is no second layout to drift from.
// ---------------------------------------------------------------------------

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
  final client = Supabase.instance.client;

  final raw = Map<String, dynamic>.from(
    await client.rpc<dynamic>('get_quote', params: {
      'p_version_id': versionId,
    }) as Map,
  );

  // The issuer's name is a separate, guarded call: a customer cannot read
  // another profile row.
  var issuer = '';
  try {
    issuer = (await client.rpc<dynamic>('get_quote_issuer', params: {
          'p_version_id': versionId,
        })) as String? ??
        '';
  } catch (e) {
    logError('quote_view.get_quote_issuer', e);
  }

  // The سجل: every issued offer of the same order, newest first.
  final history = (await client.rpc<dynamic>('get_quote_history', params: {
        'p_request_id': raw['request_id'],
      }) as List?) ??
      const [];

  final doc = QuoteDocumentData.fromApi(raw, history, issuerName: issuer);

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
      backgroundColor: Q.page,
      appBar: AppBar(
        backgroundColor: Q.primary,
        foregroundColor: Q.btnText,
        elevation: 0,
        title: Text(
          'عرض السعر',
          style: TextStyle(
            fontFamily: Q.plex,
            fontSize: context.sizes.f(16),
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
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
                    border: Border.all(color: Q.btnLine),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${quoteNumAr(async.value!.index)} من ${quoteNumAr(async.value!.count)}',
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: context.sizes.f(11),
                      color: Q.btnText,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(quoteViewProvider(widget.versionId)),
            child: const Text('جرّب تاني'),
          ),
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
      color: Q.tile,
      child: InkWell(
        onTap: () => context.push(
          '/request/${data.snapshot.requestId}/versions',
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            children: [
              const Icon(Icons.info_outline, size: 14, color: Q.copper),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'فيه نسخة أحدث — اضغط تشوفها',
                  style: TextStyle(
                    fontFamily: Q.plex,
                    fontSize: context.sizes.f(11),
                    fontWeight: FontWeight.w700,
                    color: Q.ink,
                  ),
                ),
              ),
              const Icon(Icons.chevron_left, size: 16, color: Q.copper),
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
      color: Q.tile,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          Q.ltr(
            Text(
              'عرض ${quoteOfferNoAr(d.offerNumber)}',
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: context.sizes.f(11),
                fontWeight: FontWeight.w700,
                color: Q.ink,
              ),
            ),
          ),
          const Spacer(),
          Text(
            d.validUntil == null
                ? '—'
                : 'الصلاحية حتى ${quoteDateFromIsoAr(d.validUntil)}',
            style: TextStyle(
              fontFamily: Q.plex,
              fontSize: context.sizes.f(11),
              color: d.isExpired ? Q.fail : Q.label,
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
        border: Border.all(color: Q.sheetBorder),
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

  // --- actions ------------------------------------------------------------

  Widget _actionPanel(QuoteViewData data) {
    final d = data.doc;
    final others = [
      for (var i = 1; i <= data.count; i++)
        if (i != data.index) quoteNumAr(i),
    ];

    final (String? note, Color noteColor) = switch (d) {
      _ when d.isApproved => ('العرض ده معتمد.', Q.ok),
      _ when d.isCancelled => ('العرض ده ملغي. شوف العروض التانية في الطلب.', Q.fail),
      _ when d.isExpired => ('انتهت صلاحية العرض. اطلب عرض جديد.', Q.fail),
      _ => (null, Q.label),
    };

    final canApprove = !d.isApproved && !d.isCancelled && !d.isExpired;

    return Container(
      decoration: const BoxDecoration(
        color: Q.sheet,
        border: Border(top: BorderSide(color: Q.barLine)),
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
                        color: Q.orange,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'فيه ${quoteNumAr(data.count)} عروض لك — ده العرض رقم ${quoteNumAr(data.index)}',
                        style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: context.sizes.f(13),
                          fontWeight: FontWeight.w700,
                          color: Q.ink,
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
                  fontFamily: Q.plex,
                  fontSize: context.sizes.f(11),
                  height: 1.7,
                  color: Q.label,
                ),
              ),
              Text(
                'الاعتماد بختم وتاريخ واسمك · مفيش تعديل بعد الإرسال',
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: context.sizes.f(11),
                  height: 1.7,
                  color: Q.label,
                ),
              ),
              if (note != null) ...[
                const SizedBox(height: 8),
                Text(
                  note,
                  style: TextStyle(
                    fontFamily: Q.plex,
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
                        fontFamily: Q.plex,
                        fontSize: context.sizes.f(11.5),
                        fontWeight: FontWeight.w700,
                        color: Q.copper,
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

  // --- export -------------------------------------------------------------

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
                color: Q.sheet,
                child: Builder(
                  builder: (ctx) => RepaintBoundary(
                    key: _exportKey,
                    child: SizedBox(
                      width: 358,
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

      const pageW = 595.0;
      const pageH = 842.0;
      final scale = pageW / src.width;
      final bandSrcH = pageH / scale;
      final totalH = src.height.toDouble();

      final doc0 = pw.Document();
      var y = 0.0;
      while (y < totalH) {
        final h = math.min(bandSrcH, totalH - y);
        final band = await _cutBand(src, y.toInt(), h.ceil());
        final bandPng = await band.toByteData(format: ui.ImageByteFormat.png);
        band.dispose();
        if (bandPng == null) throw StateError('band encode failed');
        doc0.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.SizedBox(
              width: pageW,
              height: pageH,
              child: pw.Image(
                pw.MemoryImage(bandPng.buffer.asUint8List()),
                fit: pw.BoxFit.none,
                alignment: pw.Alignment.topCenter,
              ),
            ),
          ),
        );
        y += h;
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
      if (mounted) showAppToast(context, 'تعذر إنشاء الـ PDF، جرّب تاني');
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

// --- small local button ----------------------------------------------------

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
        ? (enabled ? Q.primary : Q.tile)
        : (enabled ? Q.sheet : Q.tile);
    final fg = filled
        ? (enabled ? Q.btnText : Q.quiet)
        : (enabled ? Q.ink : Q.quiet);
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
            border: filled ? null : Border.all(color: Q.btnLine),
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
                    fontFamily: Q.plex,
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
