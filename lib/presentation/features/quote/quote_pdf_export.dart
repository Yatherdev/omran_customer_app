import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../l10n/app_localizations.dart';
import 'quote_document.dart';
import 'quote_pdf_pages.dart';

/// مفاتيح الـRepaintBoundary جوه مستند العرض — بتحدد فين الصفحات بتتقطع
/// وفين الترويسة والفوتر. مكانها مع بعض عشان تصدير الـPDF يفضل واضح.
class QuoteSheetKeys {
  final exportKey = GlobalKey();
  final headKey = GlobalKey();
  final dataKey = GlobalKey();
  final itemsKey = GlobalKey();
  final totalsKey = GlobalKey();
  final materialsKey = GlobalKey();
  final termsKey = GlobalKey();
  final signKey = GlobalKey();
  final footKey = GlobalKey();
}

/// الصورة المرسومة للوثيقة + البلوكات اللي ما يصحش تتقطع بين صفحتين،
/// وبلوك التوقيع اللي بيتحط في آخر صفحة.
/// الورقة نفسها: نفس الشجرة بالحرف اللي بتترسم للتصدير، من غير ما تتعلّق
/// بالـOverlay. التصدير بيرسمها مرة واحدة للقياس، ومرة لكل شريحة على حدة.
Widget quoteSheetWidget(
  QuoteDocumentData doc,
  QuoteSheetKeys keys, {
  double itemsScale = 1,
}) =>
    Positioned(
      left: -10000,
      top: 0,
      child: quoteSheetBody(doc, keys, itemsScale: itemsScale),
    );

Widget _quoteSheetDocument(
  QuoteDocumentData doc,
  QuoteSheetKeys keys, {
  double itemsScale = 1,
}) =>
    QuoteDocument(
      data: doc,
      itemsScale: itemsScale,
      headKey: keys.headKey,
      dataKey: keys.dataKey,
      itemsKey: keys.itemsKey,
      materialsKey: keys.materialsKey,
      totalsKey: keys.totalsKey,
      termsKey: keys.termsKey,
      signKey: keys.signKey,
      footKey: keys.footKey,
    );

/// [layer] بيحوّط الورقة في RepaintBoundary خاص بيها. وقت تصدير الشرايح
/// بيتقفل: الطبقة دي بتترسم مرة واحدة بحجم المستند كله وتتخزن، فبتلغّي
/// الفايدة من إن الشريحة هي اللي بتتصوّر.
/// نفس إطار الورقة (الاتجاه، المقاسات، الثيم، Material) لأي جزء بيتصدّر
/// لوحده. ترويسة صفحة البنود التابعة بتترسم بنفس الإطار ده عشان خطها
/// ومقاسها يبقوا نسخة من الورقة بالحرف.
Widget _sheetFrame(Widget child) {
  return Directionality(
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
        child: Material(color: AppColors.surface, child: child),
      ),
    ),
  );
}

Widget quoteSheetBody(
  QuoteDocumentData doc,
  QuoteSheetKeys keys, {
  bool layer = true,
  double itemsScale = 1,
}) {
  return _sheetFrame(
            Builder(
              // الورقة بترسم بعرض تصميمها (٣٥٨) مش بعرض محتوى الصفحة:
              // الـPDF بيوسّعها لعرض A4، فكل حاجة — الخطوط والخطوط
              // الرفيعة — بتكبر مع بعض زي ما هي على الشاشة بالظبط.
              builder: (ctx) => layer
                  ? RepaintBoundary(
                      key: keys.exportKey,
                      child: SizedBox(
                        width: kQuoteDocDesignWidth,
                        child: _quoteSheetDocument(doc, keys,
                            itemsScale: itemsScale),
                      ),
                    )
                  : SizedBox(
                      width: kQuoteDocDesignWidth,
                      child: _quoteSheetDocument(doc, keys,
                          itemsScale: itemsScale),
                    ),
            ),
  );
}

/// ترويسة صفحة البنود التابعة كصورة مستقلة: بتترسم بنفس عرض الورقة،
/// والتصدير بياخد ارتفاعها من هنا ويحسبها على صفحات التكملة.
Widget _itemsContinuationWidget(GlobalKey key) => Positioned(
      left: -10000,
      top: 0,
      child: RepaintBoundary(
        key: key,
        child: SizedBox(
          width: kQuoteDocDesignWidth,
          // نفس هامش الورقة الجانبي، فالأعمدة بتطلع فوق أعمدتها بالظبط.
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
                horizontal: kQuoteDocPadH),
            child: _sheetFrame(const QuoteItemsContinuationHeader()),
          ),
        ),
      ),
    );

/// بيرسم ترويسة صفحة البنود التابعة مرة واحدة ويرجّع صورتها وارتفاعها.
/// بترجع null لو الرسم ما طلعش (ساعتها الصفحات بتكمّل زي الأول، من غير
/// ترويسة — أحسن من إن التصدير كله يقع).
Future<PdfContinuationHeader?> _renderItemsContinuation(
  OverlayState overlay,
  double ratio,
) async {
  final key = GlobalKey();
  final entry = OverlayEntry(builder: (_) => _itemsContinuationWidget(key));
  overlay.insert(entry);
  try {
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderRepaintBoundary || !box.hasSize || box.size.height <= 0) {
      return null;
    }
    final image = await box.toImage(pixelRatio: ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) return null;
    return (png: data.buffer.asUint8List(), heightPx: box.size.height * ratio);
  } finally {
    entry.remove();
  }
}

/// مقاس الرسم اللي الورقة بتترسم بيه قبل ما تدخل الـPDF: ضعف عرض التصميم.
/// مافيش سقف ارتفاع بيقلل الرقم ده — كل شريحة بتترسم لوحدها، فطول المستند
/// ما بيأثرش على جودة الرسم.
const double kQuotePdfPixelRatio = 2.0;

/// بيرسم الورقة مرة واحدة للقياس بس، وبعدين كل شريحة على حدة: الشريحة
/// بتترسم، ألوانها تتقوّى، تتكبس PNG وتتحرر قبل ما اللي بعدها تبدأ — فالذاكرة
/// القصوى شريحة واحدة، مش المستند كله ولا نسخة تانية منه.
/// بيستنى لحد ما صور الورقة (اللوجو والختم) تتحل وتترسم، قبل أي تصوير.
/// التصدير كان بيصوّر بسرعة قبل ما الصور تتحل، فكان ممكن تطلع فاضية أو
/// نصها مرسوم. [maxFrames] سقف صغير عشان ما نعلّقش لو صورة اتأخرت.
Future<void> _waitForSheetImages(RenderObject root, {int maxFrames = 10}) async {
  for (var i = 0; i < maxFrames; i++) {
    var pending = false;
    void visit(RenderObject o) {
      if (o is RenderImage && o.image == null) pending = true;
      o.visitChildren(visit);
    }

    visit(root);
    if (!pending) return;
    await WidgetsBinding.instance.endOfFrame;
  }
}

/// ارتفاعات صفوف جدول البنود زي ما اترسمت بالظبط (بالبكسل المنطقي).
/// القطع بين الصفحات بيحصل على حدود الصفوف، مش على متوسط محسوب.
List<double> _itemRowHeights(RenderObject itemsRoot, int rows) {
  RenderFlex? found;
  void visit(RenderObject o) {
    if (found != null) return;
    if (o is RenderFlex && o.childCount == rows) {
      found = o;
      return;
    }
    o.visitChildren(visit);
  }

  visit(itemsRoot);
  final flex = found;
  if (flex == null) return const <double>[];
  final heights = <double>[];
  RenderBox? child = flex.firstChild;
  while (child != null) {
    heights.add(child.size.height);
    child = flex.childAfter(child);
  }
  return heights;
}

Future<Uint8List> quotePdfBytes(
  BuildContext context,
  QuoteDocumentData doc,
  QuoteSheetKeys keys, {
  required TextStyle footerStyle,
}) async {
  const ratio = kQuotePdfPixelRatio;
  final overlay = Overlay.of(context);
  final l10n = AppLocalizations.of(context);
  final formats = AppFormats.of(l10n.localeName);
  // مقاس صفوف البنود بيتغير لو الجدول مش لاقي مكان في صفحة واحدة، فالورقة
  // بتترسم من جديد بالمقاس الجديد قبل القياس.
  final itemsScale = ValueNotifier<double>(1);
  final measure = OverlayEntry(
    builder: (_) => ValueListenableBuilder<double>(
      valueListenable: itemsScale,
      builder: (_, s, __) => quoteSheetWidget(doc, keys, itemsScale: s),
    ),
  );
  // (top, height, seq): الـseq بيضمن إن كل شريحة بتبعت إشعار جديد حتى لو
  // طلبت نفس المكان تاني، فالرسم بيتبني قبل التصوير.
  final win = ValueNotifier<({double top, double height, int seq})>(
      (top: 0, height: 0, seq: 0));
  final winKey = GlobalKey();
  OverlayEntry? window;
  var measureMounted = true;
  overlay.insert(measure);
  try {
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    final sheet = keys.exportKey.currentContext!.findRenderObject()
        as RenderRepaintBoundary;
    // اللوجو والختم صور؛ بنستنى تحلّها قبل ما نبدأ نصوّر أي شريحة.
    await _waitForSheetImages(sheet);
    final size = sheet.size;
    final widthPx = (size.width * ratio).round();
    final heightPx = size.height * ratio;

    double? topOf(GlobalKey k) {
      final box = k.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return null;
      return box.localToGlobal(Offset.zero, ancestor: sheet).dy * ratio;
    }

    double? bottomOf(GlobalKey k) {
      final box = k.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return null;
      final top = box.localToGlobal(Offset.zero, ancestor: sheet).dy;
      return (top + box.size.height) * ratio;
    }

    final footTop = topOf(keys.footKey) ?? heightPx;
    final footHeightPx = (footTop == heightPx ? 0.0 : heightPx - footTop);
    final pageCapacity = quotePdfPageCapacity(
      widthPx: widthPx,
      footHeightPx: footHeightPx,
    );
    double itemsHeightPx() {
      final box = keys.itemsKey.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return 0;
      return box.size.height * ratio;
    }

    // جدول البنود لازم يركب صفحة واحدة. لو مش راكب، بنضيّق الصفوف بالتدريج
    // لحد أرضية مقروءة (٠٫٨٨ من المقاس = حوالي ١٠٫٦ نقطة على الورق)، وبعد
    // كده بس بيكمل على صفحة تانية.
    const scales = <double>[1, 0.94, 0.88];
    for (final s in scales) {
      if (itemsHeightPx() <= pageCapacity) break;
      itemsScale.value = s;
      await WidgetsBinding.instance.endOfFrame;
      await WidgetsBinding.instance.endOfFrame;
    }

    final headBottom = bottomOf(keys.headKey) ?? 0;
    // بدايات البلوكات: الصفحات بتتقطع بينهم، مش في نص أي بلوك.
    final cuts = <double>[
      for (final k in <GlobalKey>[
        keys.dataKey,
        keys.itemsKey,
        keys.materialsKey,
        keys.totalsKey,
        keys.termsKey,
        keys.signKey,
      ])
        if (topOf(k) case final t?) t,
    ]..sort();

    // لو الجدول أطول من صفحة كاملة حتى عند الأرضية: بيتقسم على صفحات عند
    // حدود الصفوف، وكل جزء بيبدأ صفحة لوحده. مفيش حالة يتشال فيها.
    final breakBefore = <double>{};
    final itemsTop = topOf(keys.itemsKey);
    final rows = doc.items.length;
    PdfContinuationHeader? itemsContinuation;
    if (itemsTop != null && rows > 1) {
      final itemsRoot = keys.itemsKey.currentContext!.findRenderObject()!;
      // ارتفاع الجدول نفسه (من غير المسافة اللي بعده).
      final blockH = (itemsRoot as RenderBox).size.height * ratio;
      if (blockH > pageCapacity) {
        // الجدول بيكمّل على صفحة تانية، فصفحات التكملة بتاخد ترويسة مكررة
        // (عنوان القسم + عناوين الأعمدة). بتترسم هنا مرة واحدة، وارتفاعها
        // بيتحسب على سعة صفحات التكملة بس.
        itemsContinuation = await _renderItemsContinuation(overlay, ratio);
        final contCost = itemsContinuation?.heightPx ?? 0;
        final rowHs = _itemRowHeights(itemsRoot, rows);
        if (rowHs.length == rows) {
          final totalRows = rowHs.fold<double>(0, (a, b) => a + b) * ratio;
          final headerPx = blockH - totalRows;
          // أول جزء بيملا صفحة كاملة لوحده؛ اللي بعده بياخد صفحة ناقص
          // الترويسة المكررة.
          var capacity = pageCapacity;
          var used = headerPx;
          var acc = 0.0;
          for (var i = 0; i < rows; i++) {
            final h = rowHs[i] * ratio;
            if (i > 0 && used + h > capacity) {
              final cut = itemsTop + headerPx + acc;
              cuts.add(cut);
              breakBefore.add(cut);
              capacity = pageCapacity - contCost;
              used = contCost + h;
              acc += h;
              continue;
            }
            used += h;
            acc += h;
          }
          cuts.sort();
        }
      }
    }

    // نافذة بارتفاع شريحة واحدة على نفس الورقة: الورقة بتترسم كاملة جوه
    // نافذة مقصوصة، فالمطلوب من المحرّك شريحة واحدة بس في المرة.
    window = OverlayEntry(
      builder: (_) => Positioned(
        left: -10000,
        top: 0,
        child: ValueListenableBuilder<({double top, double height, int seq})>(
          valueListenable: win,
          // الحدود حوالين النافذة نفسها مش حوالين الورقة: الصورة اللي
          // بتتصوّر هي الشريحة القدّ النافذة، مش المستند كله.
          builder: (_, w, __) => RepaintBoundary(
            key: winKey,
            child: SizedBox(
              width: size.width,
              height: w.height,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  minWidth: size.width,
                  maxWidth: size.width,
                  minHeight: size.height,
                  maxHeight: size.height,
                  child: Transform.translate(
                    offset: Offset(0, -w.top),
                    child: quoteSheetBody(doc, keys,
                        layer: false, itemsScale: itemsScale.value),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(window);
    measure.remove();
    measureMounted = false;
    RenderRepaintBoundary winBox() =>
        winKey.currentContext!.findRenderObject() as RenderRepaintBoundary;

    Future<ui.Image> renderBand(int top, int height) async {
      final t = math.max(0, math.min(top, heightPx.floor() - 1));
      final h = math.max(1, math.min(height, heightPx.ceil() - t));
      win.value = (top: t / ratio, height: h / ratio, seq: win.value.seq + 1);
      await WidgetsBinding.instance.endOfFrame;
      return quotePdfBoostColors(await winBox().toImage(pixelRatio: ratio));
    }

    return await quotePdfFromSheet(
      widthPx: widthPx,
      // نفس ارتفاع الصورة القديمة بالبكسل الصحيح: حسابات القطع والفوتر
      // كانت بتتم على صورة مصوّرة، فبتاخد نفس الرقم عشان ما يتغيرش ولا بكسل.
      totalHeightPx: heightPx.ceilToDouble(),
      renderBand: renderBand,
      headBottom: headBottom,
      footTop: footTop,
      cuts: cuts,
      breakBefore: breakBefore,
      itemsContinuation: itemsContinuation,
      footerStyle: footerStyle,
      l10n: l10n,
      formats: formats,
    );
  } finally {
    window?.remove();
    if (measureMounted) measure.remove();
    win.dispose();
    itemsScale.dispose();
  }
}

/// بيبني ملف الـPDF للعرض ويفتح شاشة المشاركة. بيرمي الخطأ للمتصل —
/// كل شريحة بتتحرر أول بأول جوه [quotePdfBytes]، حتى لو التصدير وقع.
Future<void> shareQuotePdf(
  BuildContext context,
  QuoteDocumentData doc,
  QuoteSheetKeys keys, {
  required TextStyle footerStyle,
}) async {
  final l10n = AppLocalizations.of(context);
  final bytes = await quotePdfBytes(
    context,
    doc,
    keys,
    footerStyle: footerStyle,
  );
  final dir = await getTemporaryDirectory();
  final safe =
      quoteOfferNoAr(doc.offerNumber).replaceAll(RegExp(r'[^0-9A-Za-z-]'), '');
  final file = File('${dir.path}/omran-quote-$safe.pdf');
  await file.writeAsBytes(bytes);
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path)], subject: l10n.quoteShareSubject),
  );
}
