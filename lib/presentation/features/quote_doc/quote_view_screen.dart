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
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../widgets/app_refresh.dart';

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

final quoteViewProvider = FutureProvider.autoDispose.family<QuoteViewData, String>((ref, versionId) async {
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
final quoteOffersProvider = FutureProvider.autoDispose.family<List<QuoteHistoryRow>, String>(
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
  final _headKey = GlobalKey();
  final _dataKey = GlobalKey();
  final _itemsKey = GlobalKey();
  final _totalsKey = GlobalKey();
  final _materialsKey = GlobalKey();
  final _termsKey = GlobalKey();
  final _signKey = GlobalKey();
  final _footKey = GlobalKey();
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
      padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 6, 4),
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
              style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading),
            ),
          ),
          if (rows.length > 1)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Text(
                '${quoteNumAr(_page + 1)} من ${quoteNumAr(rows.length)}',
                style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
              ),
            ),
        ],
      ),
    );
  }

  Widget _body(AsyncValue<List<QuoteHistoryRow>> offersAsync) {
    return offersAsync.when(
        loading: () => const AppLoadingBar(),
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
      // النقط على أرضية الصفحة، مش على الورقة: مسافة فوقها بتفصلها عن
      // حد الورقة اللي بتتقص عنده.
      padding: const EdgeInsets.only(top: 18, bottom: 8),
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
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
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
                        style: AppText.of(context).body.copyWith(color: AppColors.heading),
                      ),
                    ),
                  ],
                ),
              if (data.count > 1) const SizedBox(height: 6),
              Text(
                data.count > 1
                    ? 'الموافقة على رقم ${quoteNumAr(data.index)} تُلغي ${others.join(' و')} · مفيش اعتماد بعد انتهاء الصلاحية'
                    : 'مفيش اعتماد بعد انتهاء الصلاحية',
                style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
              ),
              Text(
                'الاعتماد بختم وتاريخ واسمك · مفيش تعديل بعد الإرسال',
                style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
              ),
              if (note != null) ...[
                const SizedBox(height: 8),
                Text(
                  note,
                  style: AppText.of(context).caption.copyWith(color: noteColor),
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
                      style: AppText.of(context).caption.copyWith(color: AppColors.accent),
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
  Future<(ui.Image, double, double, List<double>)> _renderSheet(
    QuoteDocumentData doc,
    double pixelRatio,
  ) async {
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -10000,
        top: 0,
        child: Directionality(
          textDirection: ui.TextDirection.rtl,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(Sizes.designWidth, 844),
              devicePixelRatio: 1,
              textScaler: TextScaler.noScaling,
              padding: EdgeInsets.zero,
            ),
            child: Theme(
              data: buildAppTheme(
                const Sizes(
                  width: Sizes.designWidth,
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
                    // الورقة بترسم بعرض تصميمها (٣٥٨) مش بعرض محتوى الصفحة:
                    // الـPDF بيوسّعها لعرض A4، فكل حاجة — الخطوط والخطوط
                    // الرفيعة — بتكبر مع بعض زي ما هي على الشاشة بالظبط.
                    child: SizedBox(
                      width: kQuoteDocDesignWidth,
                      child: QuoteDocument(
                        data: doc,
                        headKey: _headKey,
                        dataKey: _dataKey,
                        itemsKey: _itemsKey,
                        materialsKey: _materialsKey,
                        totalsKey: _totalsKey,
                        termsKey: _termsKey,
                        signKey: _signKey,
                        footKey: _footKey,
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

      double? topOf(GlobalKey k) {
        final box = k.currentContext?.findRenderObject();
        if (box is! RenderBox || !box.hasSize) return null;
        return box.localToGlobal(Offset.zero, ancestor: boundary).dy * ratio;
      }

      double? bottomOf(GlobalKey k) {
        final box = k.currentContext?.findRenderObject();
        if (box is! RenderBox || !box.hasSize) return null;
        final top = box.localToGlobal(Offset.zero, ancestor: boundary).dy;
        return (top + box.size.height) * ratio;
      }

      final headBottom = bottomOf(_headKey) ?? 0;
      final footTop = topOf(_footKey) ?? image.height.toDouble();
      // بدايات البلوكات: الصفحات بتتقطع بينهم، مش في نص أي بلوك.
      final cuts = <double>[
        for (final k in <GlobalKey>[
          _dataKey,
          _itemsKey,
          _materialsKey,
          _totalsKey,
          _termsKey,
          _signKey,
        ])
          if (topOf(k) case final t?) t,
      ]..sort();

      return (image, headBottom, footTop, cuts);
    } finally {
      entry.remove();
    }
  }

  Future<void> _exportPdf(QuoteDocumentData doc) async {
    if (_busy) return;
    setState(() => _busy = true);
    ui.Image? sheet;
    try {
      final (image, headBottom, footTop, cuts) = await _renderSheet(doc, 2.0);
      sheet = image;
      final rich = await quotePdfBoostColors(image);
      sheet = rich;
      final bytes = await quotePdfFromSheet(
        rich,
        headBottom: headBottom,
        footTop: footTop,
        cuts: cuts,
        footerStyle: AppPrint.of(context).meta,
      );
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
      if (mounted) showOmranToast(context, 'مش قادرين نجهّز ملف الـPDF، جرّب تاني.');
    } finally {
      // الصورة بتتحرر في كل الحالات، مش بعد النجاح بس.
      sheet?.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }
}

/// الورقة A4 مصغّرة على عرض الموبايل — نفس الودجت ونفس البكسلات.
/// الورقة نفسها: عرضها ثابت بتصميمها، وفي المنتصف بالظبط.
///
/// قبل كده الورقة كانت بتترسم بعرض التصميم (٣٥٨) وبتقعد على أول المساحة،
/// فكان بيطلع فراغ من ناحية ومفيش من الناحية التانية — والورقة مش في النص.
/// دلوقتي بتتوسّط، وبتصغّر لو الشاشة أضيق من عرضها.
Widget _sheetBox(QuoteDocumentData doc, double maxWidth) {
  const designWidth = kQuoteDocDesignWidth;
  final width = maxWidth < designWidth ? maxWidth : designWidth;
  return Center(
    child: SizedBox(
      width: width,
      child: Container(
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
      ),
    ),
  );
}

/// صفحة عرض واحدة جوّه السحب: الورقة، وشريحة صغيرة فوق حدها العلوي
/// برقم العرض لما يبقى فيه أكتر من عرض.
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
      loading: () => const AppLoadingBar(),
      error: (e, _) => QuoteErrorView(
        onRetry: () => ref.invalidate(quoteViewProvider(versionId)),
      ),
      data: (data) {
        final multi = total > 1;
        return LayoutBuilder(
          builder: (ctx, c) => AppRefresh(
            // السحب من أول المحتوى بيحدّث العرض من غير ما يقفل الشيت.
            onRefresh: () => refreshAll(ref, <ProviderOrFamily>[
              quoteViewProvider(versionId),
            ]),
            child: SingleChildScrollView(
            // تحت: مسافة على أرضية الصفحة عشان ختم الشركة والتوقيع يبانوا
            // كاملين لما العميل يوصل لآخر الورقة، والنقط تفضل بره الورقة.
            // مسافة واحدة على الاتجاهين، وفوق زي تحت (٢٢ فوق في حالة
            // العروض المتعددة عشان شريحة الرقم اللي نصها فوق الحد).
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: multi ? 22 : 12,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _sheetBox(data.doc, c.maxWidth - 24),
                // الشريحة ملزوقة في حد الورقة من فوق، نصها فوق الحد ونصها
                // جوّه — مش سطر في الصفحة.
                if (multi)
                  Positioned(
                    top: -11,
                    left: 0,
                    right: 0,
                    child: Center(child: _offerChip(context, number)),
                  ),
              ],
            ),
            ),
          ),
        );
      },
    );
  }

  Widget _offerChip(BuildContext context, int number) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.sheetBorder),
      ),
      child: Text(
        'عرض سعر ${quoteNumAr(number)}',
        style: AppText.of(context).caption.copyWith(color: AppColors.heading),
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
                  style: AppText.of(context).caption.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
