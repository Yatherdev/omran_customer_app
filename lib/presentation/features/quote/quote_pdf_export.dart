import 'dart:io';
import 'dart:math' as math;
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
Future<(ui.Image, double, double, List<double>)> renderQuoteSheet(
  BuildContext context,
  QuoteDocumentData doc,
  QuoteSheetKeys keys,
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
                  key: keys.exportKey,
                  // الورقة بترسم بعرض تصميمها (٣٥٨) مش بعرض محتوى الصفحة:
                  // الـPDF بيوسّعها لعرض A4، فكل حاجة — الخطوط والخطوط
                  // الرفيعة — بتكبر مع بعض زي ما هي على الشاشة بالظبط.
                  child: SizedBox(
                    width: kQuoteDocDesignWidth,
                    child: QuoteDocument(
                      data: doc,
                      headKey: keys.headKey,
                      dataKey: keys.dataKey,
                      itemsKey: keys.itemsKey,
                      materialsKey: keys.materialsKey,
                      totalsKey: keys.totalsKey,
                      termsKey: keys.termsKey,
                      signKey: keys.signKey,
                      footKey: keys.footKey,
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
        keys.exportKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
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

    final headBottom = bottomOf(keys.headKey) ?? 0;
    final footTop = topOf(keys.footKey) ?? image.height.toDouble();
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

    return (image, headBottom, footTop, cuts);
  } finally {
    entry.remove();
  }
}

/// بيبني ملف الـPDF للعرض ويفتح شاشة المشاركة. بيرمي الخطأ للمتصل —
  /// الصورة بتتحرر في كل الحالات، مش بعد النجاح بس.
Future<void> shareQuotePdf(
  BuildContext context,
  QuoteDocumentData doc,
  QuoteSheetKeys keys, {
  required TextStyle footerStyle,
}) async {
  final l10n = AppLocalizations.of(context);
  final formats = AppFormats.of(l10n.localeName);
  ui.Image? sheet;
  try {
    final (image, headBottom, footTop, cuts) =
        await renderQuoteSheet(context, doc, keys, 2.0);
    sheet = image;
    final rich = await quotePdfBoostColors(image);
    sheet = rich;
    final bytes = await quotePdfFromSheet(
      rich,
      headBottom: headBottom,
      footTop: footTop,
      cuts: cuts,
      footerStyle: footerStyle,
      l10n: l10n,
      formats: formats,
    );
    final dir = await getTemporaryDirectory();
    final safe = quoteOfferNoAr(doc.offerNumber)
        .replaceAll(RegExp(r'[^0-9A-Za-z-]'), '');
    final file = File('${dir.path}/omran-quote-$safe.pdf');
    await file.writeAsBytes(bytes);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: l10n.quoteShareSubject),
    );
  } finally {
    sheet?.dispose();
  }
}
