import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../core/error_log.dart';
import '../../../core/formatters.dart';
import '../../../core/tafqit.dart';
import '../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../data/receipt_repository.dart';
import 'receipt_a4_sheet.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/omran_back_button.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../core/app_failure.dart';

part 'receipt_sheet_widgets.dart';

/// إيصال دفع: ورقة واحدة ببيانات الشركة والدفعة، وزرار تنزيل ومشاركة.
class ReceiptScreen extends ConsumerStatefulWidget {
  const ReceiptScreen({super.key, required this.paymentId});

  final String paymentId;

  @override
  ConsumerState<ReceiptScreen> createState() => _ReceiptScreenState();
}

/// صورة الورقة ← PDF صفحة A4 واحدة.
///
/// الورقة بتتصوّر بمقاس A4 (٥٩٥×٨٤٢) وبعدين تتحط على الصفحة بنفس النسبة،
/// فمفيش قصّ ولا تكبير بيغيّر الترتيب.
Future<Uint8List> buildReceiptPdf(RenderRepaintBoundary boundary) async {
  assert(
    (boundary.size.width - kA4.width).abs() < 0.5 &&
        (boundary.size.height - kA4.height).abs() < 0.5,
    'الورقة مش بمقاس A4: ${boundary.size}',
  );
  final image = await boundary.toImage(pixelRatio: 2);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (data == null) throw StateError('encode failed');

  final doc = pw.Document();
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.SizedBox(
        width: kA4.width,
        height: kA4.height,
        child: pw.Image(
          pw.MemoryImage(data.buffer.asUint8List()),
          fit: pw.BoxFit.fill,
        ),
      ),
    ),
  );
  return doc.save();
}

class _ReceiptScreenState extends ConsumerState<ReceiptScreen> {
  final GlobalKey _sheet = GlobalKey();
  bool _busy = false;

  /// بيصوّر الورقة زي ما هي ويحوّلها PDF صفحة واحدة، وبعدين يشاركها.
  Future<void> _export() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final boundary =
          _sheet.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final bytes = await buildReceiptPdf(boundary);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/omran-receipt-${widget.paymentId}.pdf');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: AppLocalizations.of(context).receiptTitle,
          // على iPad شيت المشاركة محتاج نقطة ارتكاز، وإلا بيقع.
          sharePositionOrigin: const Rect.fromLTWH(0, 0, 1, 1),
        ),
      );
    } catch (e) {
      logError('receipt_screen._export', e);
      if (mounted) {
        showOmranToast(
          context,
          AppLocalizations.of(context).receiptPrepareFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final async = ref.watch(receiptProvider(widget.paymentId));
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: 12),
          child: OmranBackButton(),
        ),
        leadingWidth: 56,
        toolbarHeight: 56,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.heading,
        title: Text(AppLocalizations.of(context).receiptTitle),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const AppLoadingBar(),
        error: (e, __) => AppErrorState(
          failure: failureFrom(e, operation: 'load_receipt'),
          title: AppLocalizations.of(context).receiptLoadFailed,
          onRetry: () => ref.invalidate(receiptProvider(widget.paymentId)),
        ),
        data: (receipt) => Stack(
          clipBehavior: Clip.none,
          children: [
            ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                s.d(AppSpace.glassPadH),
                s.d(8),
                s.d(AppSpace.glassPadH),
                s.d(32),
              ),
              children: [
                _ReceiptSheet(receipt: receipt),
                SizedBox(height: s.d(AppSpace.glassGapTight)),
                Row(
                  children: [
                    Expanded(
                      child: _PillButton(
                        label: AppLocalizations.of(context).shareLabel,
                        icon: Icons.download_outlined,
                        filled: true,
                        busy: _busy,
                        onPressed: _export,
                      ),
                    ),
                    SizedBox(width: s.d(12)),
                    Expanded(
                      child: _PillButton(
                        label: AppLocalizations.of(context).shareLabel,
                        icon: Icons.ios_share,
                        filled: false,
                        busy: _busy,
                        onPressed: _export,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            // الورقة اللي بتتصوّر PDF: مرسومة بره الشاشة بمقاس A4.
            ReceiptA4Capture(boundaryKey: _sheet, receipt: receipt),
          ],
        ),
      ),
    );
  }
}

/// زرار بعرض نص الشاشة: أيقونة مادية ونص.
