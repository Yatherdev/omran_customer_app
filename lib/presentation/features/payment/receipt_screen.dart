import 'dart:io';
import 'dart:math' as math;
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
import '../../../core/kit/app_glyphs.dart';
import '../../../core/theme/theme.dart';
import '../../../core/workshop_info.dart';
import '../../../data/receipt_repository.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/app_skeleton.dart';
import '../glass/glass_kit.dart';
import '../../../widgets/omran_dialogs.dart';

/// إيصال دفع: ورقة واحدة ببيانات الشركة والدفعة، وزرار تنزيل ومشاركة.
class ReceiptScreen extends ConsumerStatefulWidget {
  const ReceiptScreen({super.key, required this.paymentId});

  final String paymentId;

  @override
  ConsumerState<ReceiptScreen> createState() => _ReceiptScreenState();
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
            width: 595,
            height: 842,
            child: pw.Image(
              pw.MemoryImage(data.buffer.asUint8List()),
              fit: pw.BoxFit.contain,
            ),
          ),
        ),
      );
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/omran-receipt-${widget.paymentId}.pdf');
      await file.writeAsBytes(await doc.save());
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], subject: 'إيصال دفع'),
      );
    } catch (e) {
      logError('receipt_screen._export', e);
      if (mounted) showOmranToast(context, 'مش قادرين نجهّز الإيصال، جرّب تاني.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final async = ref.watch(receiptProvider(widget.paymentId));
    return GlassScaffold(
      title: 'إيصال دفع',
      child: async.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(AppSpace.screenPadding),
          child: AppSkeletonList(rows: 3),
        ),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل الإيصال',
          onRetry: () => ref.invalidate(receiptProvider(widget.paymentId)),
        ),
        data: (receipt) => ListView(
          padding: EdgeInsetsDirectional.fromSTEB(
            s.d(AppSpace.glassPadH),
            s.d(8),
            s.d(AppSpace.glassPadH),
            s.d(32),
          ),
          children: [
            RepaintBoundary(
              key: _sheet,
              child: _ReceiptSheet(receipt: receipt),
            ),
            SizedBox(height: s.d(AppSpace.glassGapTight)),
            Row(
              children: [
                GlassPillButton(
                  label: 'تنزيل PDF',
                  glyph: const AppGlyph.lucide(AppGlyphs.download),
                  busy: _busy,
                  onPressed: _export,
                ),
                SizedBox(width: s.d(12)),
                GlassPillButton(
                  label: 'مشاركة',
                  glyph: const AppGlyph.lucide(AppGlyphs.share),
                  filled: false,
                  busy: _busy,
                  onPressed: _export,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
class _ReceiptSheet extends StatelessWidget {
  const _ReceiptSheet({required this.receipt});

  final PaymentReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppPrint.of(context);
    final company = receipt.companyName.isEmpty
        ? WorkshopInfo.name
        : receipt.companyName;
    final address = receipt.companyAddress.isEmpty
        ? WorkshopInfo.address
        : receipt.companyAddress;

    return GlassCard(
      radius: AppRadius.glassSheet,
      fill: AppColors.glassCardStrong,
      shadows: AppShadow.glassSheet,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
                s.d(20), s.d(22), s.d(20), s.d(20)),
            child: Column(
              children: [
                Image.asset(
                  'assets/brand/omran-lockup-dark.png',
                  height: s.d(AppSize.glassLogo),
                ),
                SizedBox(height: s.d(10)),
                Text(company, style: text.title.copyWith(color: AppColors.glassInk), textAlign: TextAlign.center),
                SizedBox(height: s.d(6)),
                Text(address, style: text.meta.copyWith(color: AppColors.glassSoft), textAlign: TextAlign.center),
                Text(
                  '${ltrIsolate(WorkshopInfo.phone1Dial)} • '
                  '${ltrIsolate(WorkshopInfo.phone2Dial)}',
                  style: text.meta.copyWith(color: AppColors.glassSoft),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const _Perforation(),
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
                s.d(20), s.d(18), s.d(20), s.d(20)),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('إيصال دفع', style: text.title.copyWith(color: AppColors.heading)),
                          SizedBox(height: s.d(5)),
                          Text(
                            'رقم الإيصال ${ltrIsolate(receipt.receiptNo)} • طلب ${ltrIsolate(receipt.orderNumber)}',
                            style: text.meta.copyWith(color: AppColors.glassSoft),
                          ),
                        ],
                      ),
                    ),
                    const _OkChip(label: 'مدفوعة'),
                  ],
                ),
                SizedBox(height: s.d(14)),
                _Kv(label: 'التاريخ', value: formatDateAr(receipt.paidAt ?? receipt.issuedAt)),
                _Kv(label: 'العميل', value: receipt.customerName),
                _Kv(label: 'نوع الدفعة', value: _kindAr(receipt.kind)),
                _Kv(label: 'طريقة الدفع', value: _methodAr(receipt.method)),
                SizedBox(height: s.d(16)),
                Container(
                  width: double.infinity,
                  padding: EdgeInsetsDirectional.fromSTEB(
                      s.d(18), s.d(18), s.d(18), s.d(16)),
                  decoration: BoxDecoration(
                    borderRadius: s.radius(AppRadius.glassAmount),
                    border: Border.all(color: AppColors.glassBorder),
                    gradient: const LinearGradient(
                      begin: Alignment(0.86, -1),
                      end: Alignment(-0.86, 1),
                      colors: [
                        AppColors.glassAmountTop,
                        AppColors.glassAmountMid,
                        AppColors.glassAmountBottom,
                      ],
                      stops: [0, 0.55, 1],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('المبلغ المدفوع', style: text.meta.copyWith(color: AppColors.glassFaint)),
                      SizedBox(height: s.d(6)),
                      // المبالغ الكبيرة بتصغّر بدل ما تعدّي بره الكارت.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(ltrIsolate(formatNumberAr(receipt.amountEgp)),
                                style: text.amount.copyWith(color: AppColors.primary)),
                            SizedBox(width: s.d(6)),
                            Text('ج.م', style: text.meta.copyWith(color: AppColors.glassGold)),
                          ],
                        ),
                      ),
                      SizedBox(height: s.d(7)),
                      Text(
                        'من إجمالي ${ltrIsolate(formatNumberAr(receipt.orderTotalEgp))} ج.م • '
                        'متبقي ${ltrIsolate(formatNumberAr(receipt.orderRemainingEgp))} ج.م',
                        style: text.meta.copyWith(color: AppColors.glassFaint),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: s.d(16)),
                Text(
                  'إيصال إلكتروني صادر من تطبيق عمران، مش فاتورة ضريبية.',
                  style: text.tiny.copyWith(color: AppColors.glassMeta),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _kindAr(String kind) => switch (kind) {
        'deposit' => 'الدفعة الأولى',
        'making' => 'دفعة التصنيع',
        'delivery' => 'دفعة التسليم',
        'balance' => 'الدفعة النهائية',
        _ => 'دفعة',
      };

  static String _methodAr(String? method) => switch (method) {
        null || '' => 'مش متسجلة',
        'vodafone_cash' || 'vodafone' => 'فودافون كاش',
        'instapay' => 'إنستاباي',
        'cash' => 'كاش',
        'bank' || 'transfer' => 'تحويل بنكي',
        _ => method,
      };
}

class _Kv extends StatelessWidget {
  const _Kv({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppPrint.of(context);
    return Container(
      padding: EdgeInsetsDirectional.symmetric(vertical: s.d(11)),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.glassLineFaint)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: text.meta.copyWith(color: AppColors.glassFaint)),
          Flexible(
            child: Text(
              value.isEmpty ? '—' : value,
              style: text.body.copyWith(color: AppColors.glassInk),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

class _OkChip extends StatelessWidget {
  const _OkChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    return Container(
      padding: EdgeInsetsDirectional.symmetric(horizontal: s.d(12), vertical: s.d(5)),
      decoration: BoxDecoration(
        color: AppColors.glassOkFill,
        borderRadius: s.radius(AppRadius.glassPill),
        border: Border.all(color: AppColors.glassOkLine),
      ),
      child: Text(label, style: AppPrint.of(context).tiny.copyWith(color: AppColors.success)),
    );
  }
}

/// خط التقطيع المنقّط بين ترويسة الشركة وباقي الإيصال.
class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    return SizedBox(
      height: s.d(1),
      width: double.infinity,
      child: CustomPaint(
        painter: _DashPainter(
          color: AppColors.glassPerforation,
          dash: s.d(7),
          gap: s.d(5),
        ),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter({required this.color, required this.dash, required this.gap});

  final Color color;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dash, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) =>
      old.color != color || old.dash != dash || old.gap != gap;
}
