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

import '../../../data/journey_repository.dart';
import '../../../data/payment_repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/live_refresh.dart';
import '../../widgets/overlays.dart';
import 'quote_action_bar.dart';
import 'quote_confirm_sheet.dart';
import 'quote_doc.dart';
import 'quote_download_sheet.dart';
import '../../../core/error_log.dart';

/// S1: عرض السعر — the quote as a paper document.
class QuoteDocumentScreen extends ConsumerStatefulWidget {
  const QuoteDocumentScreen({super.key, required this.versionId});

  final String versionId;

  @override
  ConsumerState<QuoteDocumentScreen> createState() =>
      _QuoteDocumentScreenState();
}

class _QuoteDocumentScreenState extends ConsumerState<QuoteDocumentScreen> {
  final _exportKey = GlobalKey();
  final _measureKey = GlobalKey();
  QuoteSnapshot? _snapshot;
  Object? _error;
  bool _downloading = false;
  bool _verifying = false;
  bool _verificationSent = false;
  double? _docScaledHeight;
  bool _measured = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final s = await ref
          .read(paymentRepositoryProvider)
          .getQuote(widget.versionId);
      if (mounted) {
        setState(() => _snapshot = s);
        WidgetsBinding.instance.addPostFrameCallback((_) => _measureDoc());
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// Document renders 25% larger on screen (spec 5c.2): laid out at
  /// width/1.25 inside a Transform.scale, height measured once.
  void _measureDoc() {
    if (_measured) return;
    _measured = true;
    final ctx = _measureKey.currentContext;
    if (ctx == null || !mounted) return;
    final h = ctx.size?.height;
    if (h != null) setState(() => _docScaledHeight = h * 1.25);
  }

  Widget _scaledDocument(QuoteSnapshot snap, double maxWidth) {
    const scale = 1.25;
    final w = maxWidth / scale;
    return SizedBox(
      height: _docScaledHeight ?? w * 1.5,
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.topCenter,
        child: SizedBox(
          key: _measureKey,
          width: w,
          child: QuoteDocument(snapshot: snap),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final snap = _snapshot;
    return LiveRefresh(
      specs: [('quote_versions', 'id', widget.versionId)],
      onEvent: _load,
      child: Scaffold(
      backgroundColor: Q.page,
      appBar: AppBar(
        backgroundColor: Q.sheet,
        title: const Text('عرض السعر'),
        iconTheme: const IconThemeData(color: Q.ink),
      ),
      body: snap == null
          ? Center(
              child: _error != null
                  ? TextButton(
                      onPressed: _load,
                      child: const Text('حصلت مشكلة، حاول تاني'),
                    )
                  : const CircularProgressIndicator(),
            )
          : Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (ctx, c) => SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: _scaledDocument(snap, c.maxWidth - 32),
                    ),
                  ),
                ),
                QuoteActionBar(
                  snapshot: snap,
                  busy: _downloading,
                  onConfirm: () => _openConfirm(snap),
                  onDownload: _download,
                  onRequestVerification: () => _requestVerification(snap),
                  verificationPending: _verificationSent,
                ),
              ],
            ),
      ),
    );
  }

  Future<void> _openConfirm(QuoteSnapshot snap) async {
    if (snap.expired || snap.versionStatus != 'sent') {
      showAppToast(context, 'العرض ده مش متاح للتأكيد');
      return;
    }
    final result = await showModalBottomSheet<SubmitOrderResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuoteConfirmSheet(
        snapshot: snap,
        repository: ref.read(paymentRepositoryProvider),
      ),
    );
    if (result == null || !mounted) return;
    // Push the method screen in the same frame the sheet closes.
    final route = switch (result.method) {
      'vodafone_cash' => '/pay/${result.orderId}/vodafone',
      'instapay' => '/pay/${result.orderId}/instapay',
      _ => '/visit/${result.orderId}',
    };
    context.pushReplacement(route);
  }

  Future<void> _requestVerification(QuoteSnapshot snap) async {
    if (_verifying) return;
    setState(() => _verifying = true);
    try {
      await ref
          .read(journeyRepositoryProvider)
          .requestVerification(snap.offerId);
      if (!mounted) return;
      setState(() => _verificationSent = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('اتبعت للورشة. هيراجعوا العرض ويردوا عليك.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final text = e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(text.contains('verification_already_pending')
              ? 'الطلب اتبعت خلاص ومستني المراجعة.'
              : text.contains('version_not_open')
                  ? 'العرض ده مش مفتوح للتحقق دلوقتي.'
                  : 'الطلب مانفعش، جرّب تاني.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  // ---- export -----------------------------------------------------------

  /// Lays QuoteDocument out off-screen at its natural height, once.
  Future<({ui.Image image, double height, double width})> _renderDocument(
    QuoteSnapshot snap,
    double pixelRatio,
  ) async {
    final completer = OverlayEntry(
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
              data: buildAppTheme(),
              child: Builder(
                builder: (ctx) => RepaintBoundary(
                  key: _exportKey,
                  child: SizedBox(
                    width: 358,
                    child: QuoteDocument(snapshot: snap),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(completer);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _exportKey.currentContext!.findRenderObject()
          as RenderRepaintBoundary;
      final size = boundary.size;
      final ratio = math.min(pixelRatio, 16384 / size.height);
      final image = await boundary.toImage(pixelRatio: ratio);
      return (image: image, height: size.height, width: size.width);
    } finally {
      completer.remove();
    }
  }

  Future<void> _download() async {
    final snap = _snapshot;
    if (snap == null || _downloading) return;
    setState(() => _downloading = true);
    try {
      final choice = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: Q.sheet,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (_) => const QuoteDownloadSheet(),
      );
      if (choice == null || !mounted) return;
      if (choice == 'pdf') {
        await _exportPdf(snap);
      } else {
        await _exportPng(snap);
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _exportPng(QuoteSnapshot snap) async {
    try {
      final rendered = await _renderDocument(snap, 3.0);
      final byteData = await rendered.image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      rendered.image.dispose();
      if (byteData == null) throw StateError('encode failed');
      final dir = await getTemporaryDirectory();
      final safe = (snap.orderNumber.isNotEmpty ? snap.orderNumber : snap.offerNumber).replaceAll(RegExp('[^0-9A-Za-z-]'), '');
      final file = File('${dir.path}/omran-quote-$safe.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], subject: 'عرض السعر'),
      );
    } catch (e) {
      logError('quote_document_screen._exportPng', e);
      if (mounted) {
        showAppToast(context, 'تعذر إنشاء الصورة، حاول تاني');
      }
    }
  }

  Future<void> _exportPdf(QuoteSnapshot snap) async {
    try {
      // Rasterise the whole document once at ratio 2, decode the PNG,
      // then cut it into A4-height bands. Pages are the document's own
      // pixels — the text is intentionally not selectable (spec 5e).
      final rendered = await _renderDocument(snap, 2.0);
      final byteData = await rendered.image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      rendered.image.dispose();
      if (byteData == null) throw StateError('encode failed');

      final codec = await ui.instantiateImageCodec(byteData.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      final src = frame.image;

      // A4 portrait 595x842pt, zero margins. Content width = page width,
      // so the raster is scaled to page width and bands are cut at the
      // usable page height in source pixels.
      const pageW = 595.0;
      const pageH = 842.0;
      final scale = pageW / src.width;
      final bandSrcH = pageH / scale; // usable height in source px
      final totalH = src.height.toDouble();

      final doc = pw.Document();
      var y = 0.0;
      while (y < totalH) {
        final h = math.min(bandSrcH, totalH - y);
        final band = await _cutBand(src, y.toInt(), h.ceil());
        final bandPng = await band.toByteData(format: ui.ImageByteFormat.png);
        band.dispose();
        if (bandPng == null) throw StateError('band encode failed');
        doc.addPage(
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

      final bytes = await doc.save();
      final dir = await getTemporaryDirectory();
      final safe = (snap.orderNumber.isNotEmpty ? snap.orderNumber : snap.offerNumber).replaceAll(RegExp('[^0-9A-Za-z-]'), '');
      final file = File('${dir.path}/omran-quote-$safe.pdf');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'عرض السعر',
        ),
      );
    } catch (e) {
      logError('quote_document_screen._exportPdf', e);
      if (mounted) showAppToast(context, 'تعذر إنشاء الـ PDF، حاول تاني');
    }
  }

  /// Crops [src] to the vertical band [top, top+height) and returns it as a
  /// new ui.Image at the same pixel width.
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
