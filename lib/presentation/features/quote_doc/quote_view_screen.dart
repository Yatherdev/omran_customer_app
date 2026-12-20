import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/error_log.dart';
import '../../../data/payment_repository.dart';
import '../../../data/quote_repository.dart';
import 'quote_confirm_sheet.dart';
import 'quote_document.dart';
import 'quote_pdf_pages.dart';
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

/// كل عروض الطلب — نسخة حالية لكل عرض، بترتيب العرض اللي العميل بيشوفه.
/// السحب بين العروض بيتبني على القايمة دي.
final quoteOffersProvider = FutureProvider.family<List<QuoteHistoryRow>, String>(
    (ref, versionId) async {
  var history = const <dynamic>[];
  try {
    final view =
        await ref.watch(quoteRepositoryProvider).fetchQuoteView(versionId);
    history = view.history;
  } catch (e) {
    // السجل مش حرج: لو فشل بنعرض العرض اللي اتفتح لوحده.
    logError('quote_view_screen.offers', e);
  }
  final rows = <QuoteHistoryRow>[
    for (final h in history)
      QuoteHistoryRow.fromJson(Map<String, dynamic>.from(h as Map)),
  ];
  final offers = offersOf(rows);
  if (offers.isNotEmpty) return offers;
  // مفيش سجل (عرض واحد أو داتا قديمة): العرض اللي اتفتح هو الصفحة الوحيدة.
  return <QuoteHistoryRow>[
    QuoteHistoryRow(
      quoteId: '',
      versionId: versionId,
      offerNumber: '',
      roomName: '',
      versionNo: 1,
      status: '',
      issuedAt: null,
      validUntil: null,
      total: 0,
      isCurrent: true,
      cancelledReason: null,
    ),
  ];
});

class QuoteViewScreen extends ConsumerStatefulWidget {
  const QuoteViewScreen({super.key, required this.versionId});

  final String versionId;

  @override
  ConsumerState<QuoteViewScreen> createState() => _QuoteViewScreenState();
}

class _QuoteViewScreenState extends ConsumerState<QuoteViewScreen> {
  final _exportKey = GlobalKey();
  final _totalsKey = GlobalKey();
  final _materialsKey = GlobalKey();
  bool _busy = false;

  /// السحب بين العروض: صفحة لكل عرض، والبداية على العرض اللي اتفتح.
  PageController? _pages;
  int _page = 0;

  /// نسخة العرض المعروض دلوقتي — الاعتماد والتصدير بيشتغلوا عليها.
  String _version = '';

  @override
  void dispose() {
    _pages?.dispose();
    super.dispose();
  }

  /// العرض المعتمد بيفضل لوحده على الشاشة. باقي العروض بتختفي من العرض بس
  /// وبتفضل في الداتا كسجل — مفيش حذف.
  List<QuoteHistoryRow> _visible(List<QuoteHistoryRow> rows) {
    final approved = <QuoteHistoryRow>[
      for (final row in rows)
        if (row.status == 'accepted') row,
    ];
    return approved.isEmpty ? rows : approved;
  }

  @override
  Widget build(BuildContext context) {
    final offersAsync = ref.watch(quoteOffersProvider(widget.versionId));
    return Scaffold(
      backgroundColor: AppColors.page,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _lightHeader(context, offersAsync),
            Expanded(child: _body(offersAsync)),
          ],
        ),
      ),
    );
  }

  /// هيدر فاتح: «عرض السعر» بالبني وقافل X جنبه — من غير أي شريط غامق.
  Widget _lightHeader(BuildContext context, AsyncValue<List<QuoteHistoryRow>> offers) {
    final rows = offers.hasValue ? _visible(offers.value!) : const <QuoteHistoryRow>[];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'اقفل',
            icon: const Icon(Icons.close, size: 22, color: AppColors.heading),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: Text(
              'عرض السعر',
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(17),
                fontWeight: FontWeight.w700,
                color: AppColors.heading,
              ),
            ),
          ),
          if (rows.length > 1)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Text(
                '${quoteNumAr(_page + 1)} من ${quoteNumAr(rows.length)}',
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(11),
                  fontWeight: FontWeight.w700,
                  color: AppColors.quietText,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _body(AsyncValue<List<QuoteHistoryRow>> offersAsync) {
    return offersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => QuoteErrorView(
          onRetry: () => ref.invalidate(quoteOffersProvider(widget.versionId)),
        ),
        data: (all) {
          final rows = _visible(all);
          final start =
              math.max(0, rows.indexWhere((r) => r.versionId == widget.versionId));
          _pages ??= PageController(initialPage: start);
          if (_page >= rows.length) _page = rows.length - 1;
          if (_page < 0) _page = 0;
          _version = rows[_page].versionId;
          final current = ref.watch(quoteViewProvider(_version));
          return Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: rows.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) => _QuotePage(
                    versionId: rows[i].versionId,
                    number: i + 1,
                    total: rows.length,
                  ),
                ),
              ),
              if (rows.length > 1) _pagesDots(rows.length),
              current.when(
                loading: () => const SizedBox(height: 96),
                error: (e, _) => const SizedBox(height: 96),
                data: (data) => _actionPanel(data),
              ),
            ],
          );
        },
    );
  }

  /// نقط صغيرة تحت الورقة بتوري العميل هو في أنهي عرض.
  Widget _pagesDots(int count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == _page
                    ? AppColors.brandOrange
                    : AppColors.quietLine,
              ),
            ),
        ],
      ),
    );
  }

  /// The strip under the app bar: offer number + valid-until.


  /// The A4 sheet, scaled to the phone's width. Same widget, same pixels.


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
                          ? '/quote/$_version/expired'
                          : '/quote/$_version/change',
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
                      // عرض واحد: مفيش رقم. أكتر من عرض: «اعتماد العرض ١ من ٢».
                      label: data.count > 1
                          ? 'اعتماد العرض ${quoteNumAr(data.index)} من ${quoteNumAr(data.count)}'
                          : 'اعتماد العرض',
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
    ref.invalidate(quoteOffersProvider(widget.versionId));
    ref.invalidate(quoteViewProvider(_version));
    // الموافقة بتعدّي على شاشة «تم اعتماد عرضك» الأول، وهي اللي بتكمّل
    // على شاشة طريقة الدفع.
    context.pushReplacement(
      '/quote/$_version/approved',
      extra: result,
    );
  }

  // export

  /// الصورة المرسومة للوثيقة + البلوكات اللي ما يصحش تتقطع بين صفحتين،
  /// وبلوك التوقيع اللي بيتحط في آخر صفحة.
  Future<(ui.Image, List<PdfKeepBand>)> _renderSheet(
    QuoteDocumentData doc,
    double pixelRatio, {
    int? pageNumber,
    int? pageCount,
  }) async {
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
                      width: kQuotePdfContentWidth,
                      child: QuoteDocument(
                        data: doc,
                        totalsKey: _totalsKey,
                        materialsKey: _materialsKey,
                        pageNumber: pageNumber,
                        pageCount: pageCount,
                      ),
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
      final image = await boundary.toImage(pixelRatio: ratio);
      // مكان البلوكات اللي لازم تفضل مع بعض، بالنسبة للصورة.
      PdfKeepBand? bandOf(GlobalKey k) {
        final box = k.currentContext?.findRenderObject();
        if (box is! RenderBox || !box.hasSize) return null;
        final top = box.localToGlobal(Offset.zero, ancestor: boundary).dy;
        return (top: top * ratio, bottom: (top + box.size.height) * ratio);
      }

      return (
        image,
        <PdfKeepBand>[
          if (bandOf(_materialsKey) case final b?) b,
          if (bandOf(_totalsKey) case final b?) b,
        ],
      );
    } finally {
      entry.remove();
    }
  }

  Future<void> _exportPdf(QuoteDocumentData doc) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      // عدد الصفحات مش معروف غير بعد الرسم، فبنرسم مرة نحسب بيها، وبعدين
      // نرسم تاني بالأرقام الصح.
      var (image, bands) = await _renderSheet(doc, 2.0);
      final pages = bands.length;
      image.dispose();
      final second = await _renderSheet(
        doc,
        2.0,
        pageNumber: pages,
        pageCount: pages,
      );
      image = second.$1;
      bands = second.$2;
      final bytes = await quotePdfFromSheet(image, keepTogether: bands);
      image.dispose();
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
}


/// شريط العرض: رقم العرض والصلاحية — مشترك بين الصفحة والبانل.
Widget _validityStripOf(BuildContext context, QuoteViewData data) {
    final d = data.doc;
    return Container(
      color: AppColors.cardTop,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          Directionality(textDirection: TextDirection.ltr, child:
            Text(
              'عرض ${quoteSealNoAr(d.offerNumber, d.issuedAt)}',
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

/// الورقة A4 مصغّرة على عرض الموبايل — نفس الودجت ونفس البكسلات.
Widget _sheetBox(QuoteDocumentData doc, double maxWidth) {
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

/// صفحة عرض واحدة جوّه السحب: عنوان العرض، شريط الصلاحية، والورقة.
class _QuotePage extends ConsumerWidget {
  const _QuotePage({
    required this.versionId,
    required this.number,
    required this.total,
  });

  final String versionId;
  final int number;
  final int total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(quoteViewProvider(versionId));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => QuoteErrorView(
        onRetry: () => ref.invalidate(quoteViewProvider(versionId)),
      ),
      data: (data) => Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.cardTop,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              'عرض سعر ${quoteNumAr(number)}',
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(12.5),
                fontWeight: FontWeight.w700,
                color: AppColors.heading,
              ),
            ),
          ),
          _validityStripOf(context, data),
          Expanded(
            child: LayoutBuilder(
              builder: (ctx, c) => SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: _sheetBox(data.doc, c.maxWidth - 24),
              ),
            ),
          ),
        ],
      ),
    );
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
