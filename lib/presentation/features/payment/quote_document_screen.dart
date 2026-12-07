import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../data/payment_repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';

/// Quotation-flow palette — the approved document spec, kept local so the
/// app theme stays untouched.
abstract final class Q {
  static const page = Color(0xFFF0EDE9);
  static const sheet = Color(0xFFFCFBF9);
  static const sheetBorder = Color(0xFFDDD5CA);
  static const rowLine = Color(0xFFEFE9E0);
  static const dash = Color(0xFFCFC2B2);
  static const barLine = Color(0xFFE0D8CF);
  static const btnLine = Color(0xFFD8CFC3);
  static const tile = Color(0xFFF7F4F0);
  static const btnText = Color(0xFFF6EEE0);
  static const ink = Color(0xFF2A1D14);
  static const primary = Color(0xFF4E3423);
  static const money = Color(0xFF4E4034);
  static const label = Color(0xFF7A6B5E);
  static const gold = Color(0xFF7A5A2E);
  static const copper = Color(0xFF7C5530);
  static const quiet = Color(0xFF8A7C6F);
  static const fail = Color(0xFF8C3A2B);
  static const ok = Color(0xFF3F6B4E);

  static const amiri = 'Amiri';
  static const plex = 'IBMPlexSansArabic';
}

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
  QuoteSnapshot? _snapshot;
  Object? _error;
  bool _downloading = false;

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
      if (mounted) setState(() => _snapshot = s);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snap = _snapshot;
    return Scaffold(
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
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: QuoteDocument(snapshot: snap),
                  ),
                ),
                _QuoteActionBar(
                  snapshot: snap,
                  busy: _downloading,
                  onConfirm: () => _openConfirm(snap),
                  onDownload: _download,
                ),
              ],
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
        builder: (_) => const _DownloadSheet(),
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
      final safe = snap.offerNumber.replaceAll(RegExp('[^0-9A-Za-z-]'), '');
      final file = File('${dir.path}/omran-quote-$safe.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], subject: 'عرض السعر'),
      );
    } catch (_) {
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
      final safe = snap.offerNumber.replaceAll(RegExp('[^0-9A-Za-z-]'), '');
      final file = File('${dir.path}/omran-quote-$safe.pdf');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'عرض السعر',
        ),
      );
    } catch (_) {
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

// ---------------------------------------------------------------------------
// The document itself — pure, stateless, no scrollable. This is the export
// unit AND the on-screen sheet.
// ---------------------------------------------------------------------------

class QuoteDocument extends StatelessWidget {
  const QuoteDocument({super.key, required this.snapshot});

  final QuoteSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    return Container(
      decoration: BoxDecoration(
        color: Q.sheet,
        border: Border.all(color: Q.sheetBorder),
      ),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Letterhead(),
          const SizedBox(height: 13),
          Container(height: 1, color: Q.primary),
          const SizedBox(height: 15),
          _MetaRow(snapshot: s),
          const SizedBox(height: 15),
          _ClientBlock(snapshot: s),
          const SizedBox(height: 15),
          _ItemsTable(snapshot: s),
          const SizedBox(height: 12),
          Container(height: 1, color: Q.copper),
          const SizedBox(height: 15),
          _TotalRow(total: s.total),
          const SizedBox(height: 17),
          const _Perforation(),
          const SizedBox(height: 13),
          if (s.hasDeposit) _DepositBlock(snapshot: s),
          if ((s.termsAr ?? '').isNotEmpty) ...[
            const SizedBox(height: 13),
            _TermsBlock(text: s.termsAr!),
          ],
        ],
      ),
    );
  }
}

class _Letterhead extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'وود',
                style: TextStyle(
                  fontFamily: Q.amiri,
                  fontSize: 33,
                  height: 0.86,
                  letterSpacing: -0.4,
                  color: Q.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'للأثاث والتصنيع',
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 6.4,
                  letterSpacing: 2.1,
                  color: Q.gold,
                ),
              ),
            ],
          ),
        ),
        const Text(
          'عرض سعر',
          style: TextStyle(
            fontFamily: Q.plex,
            fontSize: 6.6,
            letterSpacing: 2.4,
            color: Q.label,
          ),
        ),
      ],
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.snapshot});

  final QuoteSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final date = snapshot.issuedAt == null
        ? '—'
        : DateFormat('d MMMM y', 'ar').format(snapshot.issuedAt!);
    final valid = snapshot.validUntil == null
        ? '—'
        : DateFormat('d MMMM y', 'ar')
            .format(DateTime.tryParse(snapshot.validUntil!) ?? DateTime.now());
    return Row(
      children: [
        _MetaCell(label: 'رقم العرض', value: snapshot.offerNumber),
        _MetaCell(label: 'التاريخ', value: date),
        _MetaCell(label: 'صالح لحد', value: valid),
      ],
    );
  }
}

class _MetaCell extends StatelessWidget {
  const _MetaCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: Q.plex,
              fontSize: 6.4,
              letterSpacing: 1.3,
              color: Q.label,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontFamily: Q.amiri,
              fontSize: 9.8,
              fontWeight: FontWeight.w700,
              color: Q.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClientBlock extends StatelessWidget {
  const _ClientBlock({required this.snapshot});

  final QuoteSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'السيد',
          style: TextStyle(
            fontFamily: Q.plex,
            fontSize: 6.4,
            letterSpacing: 1.3,
            color: Q.label,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          snapshot.clientName.isEmpty ? '—' : snapshot.clientName,
          style: const TextStyle(
            fontFamily: Q.amiri,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Q.ink,
          ),
        ),
        const SizedBox(height: 2),
        Directionality(
          textDirection: ui.TextDirection.ltr,
          child: Text(
            snapshot.clientPhone,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: Q.plex,
              fontSize: 8.4,
              color: Q.label,
            ),
          ),
        ),
      ],
    );
  }
}

class _ItemsTable extends StatelessWidget {
  const _ItemsTable({required this.snapshot});

  final QuoteSnapshot snapshot;

  static String _money(num v) =>
      '${NumberFormat('#,##0', 'en').format(v)} ج.م';

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    // One shared grid for header/items/subtotals/total:
    // 1fr / 46 / 88 — the money column never wraps.
    return Column(
      children: [
        // Header
        _grid(
          children: const [
            _GridCell(Text('البند', style: _headStyle), flex: 1),
            _GridCell(Text('الكمية', style: _headStyle, textAlign: TextAlign.center), flex: 0, width: 46),
            _GridCell(Text('الإجمالي', style: _headStyle), flex: 0, width: 88),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 7),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Divider(height: 1, color: Q.primary),
          ),
        ),
        if (s.hasLineItems)
          for (var i = 0; i < s.items.length; i++)
            _ItemRow(
              item: s.items[i],
              last: i == s.items.length - 1,
              money: _money,
            ),
        if (!s.hasLineItems)
          _ItemRow.fallback(total: s.total, money: _money),
        // Subtotals
        _SubRow(label: 'الإجمالي قبل الإضافات', value: s.subtotal, money: _money),
        if (s.transport > 0)
          _SubRow(label: 'النقل', value: s.transport, money: _money),
        if (s.installation > 0)
          _SubRow(label: 'التركيب', value: s.installation, money: _money),
      ],
    );
  }

  Widget _grid({required List<Widget> children}) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}

const _headStyle = TextStyle(
  fontFamily: Q.plex,
  fontSize: 6.4,
  letterSpacing: 1.4,
  color: Q.label,
);

class _GridCell extends StatelessWidget {
  const _GridCell(this.child, {this.flex = 0, this.width});

  final Widget child;
  final int flex;
  final double? width;

  @override
  Widget build(BuildContext context) {
    if (width != null) return SizedBox(width: width, child: child);
    return Expanded(flex: flex, child: child);
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, required this.last, required this.money})
      : isFallback = false,
        fallbackTotal = 0;

  const _ItemRow.fallback(
      {required double total, required this.money})
      : item = null,
        last = true,
        isFallback = true,
        fallbackTotal = total;

  final QuoteDocItem? item;
  final bool last;
  final bool isFallback;
  final double fallbackTotal;
  final String Function(num) money;

  @override
  Widget build(BuildContext context) {
    final it = item ??
        const QuoteDocItem(title: '', spec: '', quantity: 0, lineTotal: 0);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Q.rowLine)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Name + spec + thumbnail zone
          Expanded(
            flex: 1,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isFallback ? 'عرض السعر' : it.title,
                        style: const TextStyle(
                          fontFamily: Q.amiri,
                          fontSize: 11,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          color: Q.ink,
                        ),
                      ),
                      if (!isFallback && it.spec.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Text(
                            it.spec,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: Q.plex,
                              fontSize: 7.4,
                              color: Q.label,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // 27x27 thumb placeholder with line icon
                Container(
                  width: 27,
                  height: 27,
                  color: Q.tile,
                  child: const Icon(
                    Icons.crop_original_outlined,
                    size: 14,
                    color: Q.label,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 46,
            child: Text(
              isFallback ? '—' : '${it.quantity}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: Q.amiri,
                fontSize: 10.4,
                fontWeight: FontWeight.w700,
                color: Q.ink,
              ),
            ),
          ),
          SizedBox(
            width: 88,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                money(isFallback ? fallbackTotal : it.lineTotal),
                style: const TextStyle(
                  fontFamily: Q.amiri,
                  fontSize: 10.4,
                  fontWeight: FontWeight.w700,
                  color: Q.money,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubRow extends StatelessWidget {
  const _SubRow({
    required this.label,
    required this.value,
    required this.money,
  });

  final String label;
  final double value;
  final String Function(num) money;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 8.8,
                  color: Q.label,
                ),
              ),
            ),
          ),
          const SizedBox(width: 46),
          SizedBox(
            width: 88,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                money(value),
                style: const TextStyle(
                  fontFamily: Q.amiri,
                  fontSize: 10.4,
                  fontWeight: FontWeight.w700,
                  color: Q.money,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.total});

  final double total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: const Text(
              'الإجمالي',
              style: TextStyle(
                fontFamily: Q.amiri,
                fontSize: 11.4,
                fontWeight: FontWeight.w700,
                color: Q.ink,
              ),
            ),
          ),
        ),
        const SizedBox(width: 46),
        Directionality(
          textDirection: ui.TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                'ج.م',
                style: TextStyle(
                  fontFamily: Q.amiri,
                  fontSize: 9.6,
                  color: Q.label,
                ),
              ),
              const SizedBox(width: 3),
              Text(
                NumberFormat('#,##0', 'en').format(total),
                style: const TextStyle(
                  fontFamily: Q.amiri,
                  fontSize: 28,
                  letterSpacing: -1,
                  fontWeight: FontWeight.w700,
                  color: Q.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 1,
      child: CustomPaint(painter: _DashPainter()),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Q.dash
      ..strokeWidth = 1;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, 0.5),
        Offset(math.min(x + 2, size.width), 0.5),
        paint,
      );
      x += 7; // dash 2, gap 5
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DepositBlock extends StatelessWidget {
  const _DepositBlock({required this.snapshot});

  final QuoteSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    String money(num v) =>
        '${NumberFormat('#,##0', 'en').format(v)} ج.م';
    return Row(
      children: [
        Expanded(
          child: _DepositCell(
            label: 'مقدم ${s.depositPercent}% عند التأكيد',
            value: money(s.depositEgp!),
            loud: true,
          ),
        ),
        Expanded(
          child: _DepositCell(
            label: 'الباقي عند التسليم',
            value: money(s.balanceEgp ?? 0),
            loud: false,
          ),
        ),
      ],
    );
  }
}

class _DepositCell extends StatelessWidget {
  const _DepositCell({
    required this.label,
    required this.value,
    required this.loud,
  });

  final String label;
  final String value;
  final bool loud;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: Q.plex,
            fontSize: 6.4,
            letterSpacing: 1.2,
            color: Q.label,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontFamily: Q.amiri,
            fontSize: 14.2,
            fontWeight: FontWeight.w700,
            color: loud ? Q.ink : Q.label,
          ),
        ),
      ],
    );
  }
}

class _TermsBlock extends StatelessWidget {
  const _TermsBlock({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(height: 1, color: Q.rowLine),
        const SizedBox(height: 9),
        Text(
          text,
          style: const TextStyle(
            fontFamily: Q.plex,
            fontSize: 7.2,
            height: 1.9,
            color: Q.quiet,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pinned action bar
// ---------------------------------------------------------------------------

class _QuoteActionBar extends StatelessWidget {
  const _QuoteActionBar({
    required this.snapshot,
    required this.busy,
    required this.onConfirm,
    required this.onDownload,
  });

  final QuoteSnapshot snapshot;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final total = NumberFormat('#,##0', 'en').format(snapshot.total);
    final canConfirm =
        snapshot.versionStatus == 'sent' && !snapshot.expired;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: Q.page,
        border: Border(top: BorderSide(color: Q.barLine)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'الإجمالي',
                  style: TextStyle(
                    fontFamily: Q.plex,
                    fontSize: 8.6,
                    letterSpacing: 1.2,
                    color: Q.label,
                  ),
                ),
                Text(
                  '$total ج.م',
                  style: const TextStyle(
                    fontFamily: Q.amiri,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Q.primary,
                  ),
                ),
              ],
            ),
            const Spacer(),
            _BarButton(
              label: 'تحميل',
              filled: false,
              onTap: onDownload,
            ),
            const SizedBox(width: 8),
            _BarButton(
              label: 'تأكيد الطلب',
              filled: true,
              enabled: canConfirm && !busy,
              onTap: onConfirm,
            ),
          ],
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.label,
    required this.filled,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final bool filled;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Material(
        color: filled
            ? (enabled ? Q.primary : Q.sheetBorder)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: filled ? null : Border.all(color: Q.btnLine),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: filled
                    ? (enabled ? Q.btnText : Q.quiet)
                    : Q.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// S2: تأكيد الطلب — modal sheet over S1
// ---------------------------------------------------------------------------

class QuoteConfirmSheet extends ConsumerStatefulWidget {
  const QuoteConfirmSheet({
    super.key,
    required this.snapshot,
    required this.repository,
  });

  final QuoteSnapshot snapshot;
  final PaymentRepository repository;

  @override
  ConsumerState<QuoteConfirmSheet> createState() => _QuoteConfirmSheetState();
}

class _QuoteConfirmSheetState extends ConsumerState<QuoteConfirmSheet> {
  String _method = 'vodafone_cash';
  bool _busy = false;
  String? _error;

  static const _methods = [
    ('vodafone_cash', 'فودافون كاش', 'تحويل فوري من المحفظة', true),
    ('instapay', 'إنستاباي', 'من حسابك البنكي', false),
    ('cash_at_workshop', 'كاش في الورشة', 'بعد المعاينة والاتفاق النهائي', false),
  ];

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.repository.submitOrder(
        versionId: widget.snapshot.offerId,
        method: _method,
      );
      if (mounted) Navigator.of(context).pop(result);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _mapError(e);
        });
      }
    }
  }

  String _mapError(Object e) {
    final msg = e.toString();
    if (msg.contains('offer_expired')) return 'العرض انتهت صلاحيته';
    if (msg.contains('already')) return 'الطلب اتأكد قبل كده';
    if (msg.contains('terms_required')) return 'لازم توافق على الشروط';
    return 'حصلت مشكلة، حاول تاني';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.snapshot;
    final deposit = s.depositEgp ?? 0;
    final total = s.total;
    return Container(
      decoration: const BoxDecoration(
        color: Q.sheet,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 3,
              decoration: BoxDecoration(
                color: Q.btnLine,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: GestureDetector(
                onTap: _busy ? null : () => Navigator.of(context).pop(),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Q.sheet,
                    border: Border.all(color: Q.barLine),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(Icons.close, size: 14, color: Q.primary),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'تأكيد الطلب',
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Q.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'هتدفع المقدم دلوقتي عشان نبدأ التنفيذ، والباقي عند التسليم.',
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 11,
                      height: 1.6,
                      color: Q.label,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${NumberFormat('#,##0', 'en').format(deposit)}',
                        style: const TextStyle(
                          fontFamily: Q.amiri,
                          fontSize: 33,
                          letterSpacing: -0.5,
                          fontWeight: FontWeight.w700,
                          color: Q.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'ج.م',
                        style: TextStyle(
                          fontFamily: Q.amiri,
                          fontSize: 11,
                          color: Q.label,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'مقدم ${s.depositPercent ?? 40}% من إجمالي '
                    '${NumberFormat('#,##0', 'en').format(total)} ج.م',
                    style: const TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 9,
                      color: Q.label,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            for (final (id, title, sub, fastest) in _methods) ...[
              _MethodRow(
                id: id,
                title: title,
                subtitle: sub,
                fastest: fastest,
                selected: _method == id,
                onTap: _busy ? null : () => setState(() => _method = id),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: Material(
                color: _busy ? Q.sheetBorder : Q.primary,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: _busy ? null : _submit,
                  borderRadius: BorderRadius.circular(14),
                  child: Center(
                    child: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Q.btnText,
                            ),
                          )
                        : const Text(
                            'ادفع المقدم وابدأ التنفيذ',
                            style: TextStyle(
                              fontFamily: Q.plex,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Q.btnText,
                            ),
                          ),
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 9.5,
                  color: Q.fail,
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Text.rich(
              TextSpan(
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 9.5,
                  height: 1.5,
                  color: Q.label,
                ),
                children: [
                  TextSpan(text: 'بالتأكيد أنت موافق على شروط التنفيذ و'),
                  TextSpan(
                    text: 'الاستبدال.',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: '\nهيوصلك إيصال الدفع على الواتساب فورًا.'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _MethodRow extends StatelessWidget {
  const _MethodRow({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.fastest,
    required this.selected,
    required this.onTap,
  });

  final String id;
  final String title;
  final String subtitle;
  final bool fastest;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? Q.tile : Q.sheet,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? Q.primary : Q.barLine,
          ),
        ),
        child: Row(
          children: [
            // Radio at the leading (right in RTL)
            Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? Q.primary : Q.btnLine,
                  width: selected ? 2 : 1.5,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Q.primary,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Q.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 11,
                      color: Q.label,
                    ),
                  ),
                ],
              ),
            ),
            if (fastest)
              Container(
                height: 17,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4EEDF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Q.btnLine),
                ),
                child: const Center(
                  child: Text(
                    'الأسرع',
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 8.5,
                      color: Q.gold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Download chooser sheet
// ---------------------------------------------------------------------------

class _DownloadSheet extends StatelessWidget {
  const _DownloadSheet();

  @override
  Widget build(BuildContext context) {
    Widget row(String value, String title, String sub, IconData icon) {
      return InkWell(
        onTap: () => Navigator.of(context).pop(value),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(icon, size: 22, color: Q.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Q.ink,
                      ),
                    ),
                    Text(
                      sub,
                      style: const TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 8.4,
                        color: Q.label,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Q.btnLine,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'تحميل العرض',
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Q.ink,
                ),
              ),
            ),
          ),
          row('png', 'صورة كاملة', 'صورة واحدة فيها العرض كله',
              Icons.image_outlined),
          row('pdf', 'PDF', 'صفحات A4 للطباعة', Icons.picture_as_pdf_outlined),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
