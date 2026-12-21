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
import '../../../data/receipt_repository.dart';
import 'receipt_a4_sheet.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/omran_back_button.dart';
import '../../../widgets/omran_dialogs.dart';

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
          subject: 'إيصال دفع',
          // على iPad شيت المشاركة محتاج نقطة ارتكاز، وإلا بيقع.
          sharePositionOrigin: const Rect.fromLTWH(0, 0, 1, 1),
        ),
      );
    } catch (e) {
      logError('receipt_screen._export', e);
      if (mounted) {
        showOmranToast(context, 'مش قادرين نجهّز الإيصال، جرّب تاني.');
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
        title: const Text('إيصال دفع'),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const AppLoadingBar(),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل الإيصال',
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
                        label: 'تنزيل PDF',
                        icon: Icons.download_outlined,
                        filled: true,
                        busy: _busy,
                        onPressed: _export,
                      ),
                    ),
                    SizedBox(width: s.d(12)),
                    Expanded(
                      child: _PillButton(
                        label: 'مشاركة',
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
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final ink = filled ? AppColors.onDarkSoft : AppColors.primary;
    return SizedBox(
      height: s.d(AppSize.glassButton),
      child: Material(
        color: filled ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: busy ? null : onPressed,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: filled ? null : Border.all(color: AppColors.sheetBorder),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (busy)
                    SizedBox(
                      width: s.d(16),
                      height: s.d(16),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: ink,
                      ),
                    )
                  else
                    Icon(icon, size: s.d(18), color: ink),
                  SizedBox(width: s.d(8)),
                  Text(
                    label,
                    style: AppText.of(context).body.copyWith(color: ink),
                  ),
                ],
              ),
            ),
          ),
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
    // المعادلة لازم تقفل دايمًا: إجمالي الطلب − المدفوع = المتبقي.
    assert(
      (receipt.orderTotalEgp - receipt.orderPaidEgp - receipt.orderRemainingEgp)
              .abs() <
          0.01,
      'الإيصال مش متوازن: ${receipt.orderTotalEgp} - '
      '${receipt.orderPaidEgp} != ${receipt.orderRemainingEgp}',
    );
    final s = Sizes.of(context);
    final text = AppPrint.of(context);
    final date = formatDateAr(receipt.paidAt ?? receipt.issuedAt);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: s.radius(AppRadius.glassSheet),
        border: Border.all(color: AppColors.sheetBorder),
      ),
      padding: EdgeInsetsDirectional.fromSTEB(
        s.d(16),
        s.d(16),
        s.d(16),
        s.d(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // الترويسة: العنوان يمين واللوجو شمال، وتحتها الخط الذهبي.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'إيصال دفع',
                      style: text.title.copyWith(color: AppColors.heading),
                    ),
                    SizedBox(height: s.d(4)),
                    Text(
                      'دفعة على حساب طلب تصنيع',
                      style: text.meta.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              SizedBox(width: s.d(10)),
              Image.asset(
                'assets/brand/omran-lockup-dark.png',
                height: s.d(AppSize.glassLogo),
              ),
            ],
          ),
          SizedBox(height: s.d(12)),
          Container(height: s.d(1.5), color: AppColors.glassGold),
          SizedBox(height: s.d(14)),
          // شبكة ٢×٢: رقم الإيصال والحالة يمين، رقم الطلب والتاريخ شمال.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Field(
                  label: 'رقم الإيصال',
                  value: receipt.receiptNo,
                  center: true,
                ),
              ),
              Expanded(
                child: _Field(
                  label: 'رقم الطلب',
                  value: receipt.orderNumber,
                  center: true,
                ),
              ),
            ],
          ),
          SizedBox(height: s.d(12)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Field(
                  label: 'الحالة',
                  value: 'مدفوعة',
                  valueColor: AppColors.deepSuccess,
                  center: true,
                ),
              ),
              Expanded(
                child: _Field(label: 'التاريخ', value: date, center: true),
              ),
            ],
          ),
          SizedBox(height: s.d(14)),
          // بلوك المبلغ: المبلغ والتفقيط، والختم على الشمال.
          Container(
            padding: EdgeInsetsDirectional.fromSTEB(
              s.d(14),
              s.d(14),
              s.d(14),
              s.d(12),
            ),
            decoration: BoxDecoration(
              color: AppColors.warmBg,
              borderRadius: s.radius(AppRadius.glassAmount),
              border: Border.all(color: AppColors.warmBorder),
            ),
            child: Row(
              children: [
                const _PaidStamp(),
                SizedBox(width: s.d(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'المبلغ المدفوع',
                        style: text.meta.copyWith(color: AppColors.warm),
                      ),
                      SizedBox(height: s.d(4)),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          formatEgp(receipt.amountEgp),
                          style: text.amount.copyWith(
                            color: AppColors.heading,
                            fontFamily: AppText.sans,
                          ),
                        ),
                      ),
                      SizedBox(height: s.d(4)),
                      Text(
                        tafqitEgp(receipt.amountEgp),
                        style: text.meta.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: s.d(6)),
          _Kv(label: 'العميل', value: receipt.customerName),
          _Kv(label: 'نوع الدفعة', value: _kindAr(receipt.kind)),
          _Kv(label: 'طريقة الدفع', value: _methodAr(receipt.method)),
          _Kv(label: 'إجمالي الطلب', value: formatEgp(receipt.orderTotalEgp)),
          _Kv(
            label: 'المتبقي بعد الدفعة',
            value: formatEgp(receipt.orderRemainingEgp),
          ),
          SizedBox(height: s.d(12)),
          Text(
            'إيصال إلكتروني صادر من تطبيق عمران، مش فاتورة ضريبية.',
            style: text.tiny.copyWith(color: AppColors.quieterText),
            textAlign: TextAlign.center,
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
    'cash' || 'cash_at_workshop' => 'كاش',
    'bank' || 'transfer' => 'تحويل بنكي',
    _ => method,
  };
}

/// خانة بعنوان صغير فوق وقيمة تحتها.
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    this.center = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool center;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppPrint.of(context);
    return Column(
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.end,
      children: [
        Text(label, style: text.meta.copyWith(color: AppColors.muted)),
        SizedBox(height: s.d(3)),
        Text(
          value,
          style: text.body.copyWith(color: valueColor ?? AppColors.heading),
          textAlign: center ? TextAlign.center : TextAlign.end,
        ),
      ],
    );
  }
}

/// ختم «مدفوعة» المائل على بلوك المبلغ.
class _PaidStamp extends StatelessWidget {
  const _PaidStamp();

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppPrint.of(context);
    return Transform.rotate(
      angle: -0.12,
      child: Container(
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: s.d(10),
          vertical: s.d(8),
        ),
        decoration: BoxDecoration(
          borderRadius: s.radius(AppRadius.control),
          border: Border.all(color: AppColors.warm, width: 1.2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('مدفوعة', style: text.tiny.copyWith(color: AppColors.warm)),
            SizedBox(height: s.d(2)),
            Text('OMRAN', style: text.tiny.copyWith(color: AppColors.warm)),
          ],
        ),
      ),
    );
  }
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

/// خط التقطيع المنقّط بين ترويسة الشركة وباقي الإيصال.
