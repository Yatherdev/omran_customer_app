import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/payment_repository.dart';
import '../../widgets/overlays.dart';
import 'quote_document_screen.dart' show Q;

String _egp(num v) => '${NumberFormat('#,##0', 'en').format(v)} ج.م';

final _paymentProvider = FutureProvider.family<OrderPayment?, String>(
  (ref, requestId) =>
      ref.watch(paymentRepositoryProvider).fetchDepositPayment(requestId),
);

final _configProvider = FutureProvider<Map<String, dynamic>>(
  (ref) => ref.watch(paymentRepositoryProvider).getPublicConfig(),
);

String _cfg(Map<String, dynamic>? c, String k) {
  final v = c?[k];
  if (v == null) return '';
  final s = v.toString();
  return s.startsWith('TODO-OWNER') ? '' : s;
}

// ---------------------------------------------------------------------------
// S3 / S6 — transfer instructions (vodafone_cash | instapay)
// ---------------------------------------------------------------------------

class TransferInstructionsScreen extends ConsumerWidget {
  const TransferInstructionsScreen({
    super.key,
    required this.requestId,
    required this.method,
  });

  final String requestId;
  final String method; // 'vodafone_cash' | 'instapay'

  bool get _isVodafone => method == 'vodafone_cash';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payment = ref.watch(_paymentProvider(requestId));
    final config = ref.watch(_configProvider).valueOrNull;
    final pay = payment.valueOrNull;
    final amount = pay?.amountEgp ?? 0;
    final number =
        _cfg(config, _isVodafone ? 'vodafone_number' : 'instapay_address');
    final whatsapp = _cfg(config, 'whatsapp');

    return Scaffold(
      backgroundColor: Q.page,
      appBar: AppBar(
        backgroundColor: Q.sheet,
        title: Text(_isVodafone ? 'فودافون كاش' : 'إنستاباي'),
        iconTheme: const IconThemeData(color: Q.ink),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('المطلوب تحويله',
                    style: TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 8.4,
                        color: Q.label)),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      NumberFormat('#,##0', 'en').format(amount),
                      style: const TextStyle(
                        fontFamily: Q.amiri,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: Q.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text('ج.م',
                        style: TextStyle(
                            fontFamily: Q.amiri,
                            fontSize: 9.6,
                            color: Q.label)),
                  ],
                ),
                const SizedBox(height: 8),
                Text('المقدم ${_cfg(config, 'deposit_percent').isEmpty ? 40 : _cfg(config, 'deposit_percent')}%',
                    style: const TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 8.4,
                        color: Q.quiet)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Card(
            child: Column(
              children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: i == 2 ? 0 : 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Q.tile,
                          ),
                          child: Center(
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                fontFamily: Q.amiri,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Q.primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              switch (i) {
                                0 => _isVodafone
                                    ? 'افتح تطبيق فودافون كاش وحوّل المبلغ'
                                    : 'افتح تطبيق إنستاباي وحوّل المبلغ',
                                1 => 'اكتب رقم الطلب في خانة الملاحظات',
                                _ => 'ارفع صورة التحويل عشان نراجعها',
                              },
                              style: const TextStyle(
                                fontFamily: Q.plex,
                                fontSize: 9,
                                height: 1.6,
                                color: Q.ink,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (number.isNotEmpty) ...[
            const SizedBox(height: 12),
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isVodafone ? 'رقم المحفظة' : 'عنوان إنستاباي',
                    style: const TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 8.4,
                        color: Q.label),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Directionality(
                          textDirection: ui.TextDirection.ltr,
                          child: Text(
                            number,
                            style: const TextStyle(
                              fontFamily: Q.amiri,
                              fontSize: 14.2,
                              fontWeight: FontWeight.w700,
                              color: Q.ink,
                            ),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await Clipboard.setData(
                              ClipboardData(text: number));
                          if (context.mounted) {
                            showAppToast(context, 'تم النسخ');
                          }
                        },
                        child: const Text('نسخ',
                            style: TextStyle(
                                fontFamily: Q.plex,
                                fontSize: 8.8,
                                color: Q.primary)),
                      ),
                    ],
                  ),
                  if (!_isVodafone) ...[
                    const SizedBox(height: 6),
                    const Text('اكتب رقم الطلب في خانة الملاحظات',
                        style: TextStyle(
                            fontFamily: Q.plex,
                            fontSize: 8.4,
                            color: Q.label)),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: Q.page,
            border: Border(top: BorderSide(color: Q.barLine)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: pay == null
                      ? null
                      : () => context.pushReplacement(
                            '/pay/$requestId/proof?payment=${pay.id}',
                          ),
                  style: FilledButton.styleFrom(
                    backgroundColor: Q.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('رفعت التحويل',
                      style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Q.btnText)),
                ),
              ),
              if (whatsapp.isNotEmpty)
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse('https://wa.me/$whatsapp'),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: const Text('مش عارف تحوّل؟',
                      style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 11,
                          color: Q.primary)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Q.sheet,
        border: Border.all(color: Q.sheetBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// S4 — upload transfer proof  +  S5 — under review
// ---------------------------------------------------------------------------

class PaymentProofScreen extends ConsumerStatefulWidget {
  const PaymentProofScreen({
    super.key,
    required this.requestId,
    required this.paymentId,
  });

  final String requestId;
  final String paymentId;

  @override
  ConsumerState<PaymentProofScreen> createState() => _PaymentProofScreenState();
}

class _PaymentProofScreenState extends ConsumerState<PaymentProofScreen> {
  final _picker = ImagePicker();
  XFile? _image;
  final _refController = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _pick() async {
    final f = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (f != null && mounted) setState(() => _image = f);
  }

  Future<void> _send() async {
    final img = _image;
    if (img == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await img.readAsBytes();
      await ref.read(paymentRepositoryProvider).submitPaymentProof(
            paymentId: widget.paymentId,
            requestId: widget.requestId,
            bytes: bytes,
            reference: _refController.text.trim().isEmpty
                ? null
                : _refController.text.trim(),
          );
      ref.invalidate(_paymentProvider(widget.requestId));
      if (mounted) {
        context.pushReplacement('/pay/${widget.requestId}/review');
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'تعذر رفع الصورة، حاول تاني';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = _image;
    return Scaffold(
      backgroundColor: Q.page,
      appBar: AppBar(
        backgroundColor: Q.sheet,
        title: const Text('ارفع صورة التحويل'),
        iconTheme: const IconThemeData(color: Q.ink),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GestureDetector(
            onTap: _pick,
            child: img == null
                ? Container(
                    height: 140,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Q.tile,
                      border: Border.all(
                        color: Q.dash,
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined,
                            size: 28, color: Q.copper),
                        SizedBox(height: 8),
                        Text('اضغط وارفع صورة التحويل',
                            style: TextStyle(
                                fontFamily: Q.plex,
                                fontSize: 11,
                                color: Q.ink)),
                        SizedBox(height: 4),
                        Text('تقدر ترفع صورة واحدة',
                            style: TextStyle(
                                fontFamily: Q.plex,
                                fontSize: 8.4,
                                color: Q.label)),
                      ],
                    ),
                  )
                : Stack(
                    children: [
                      ClipRect(
                        child: Image.network(
                          img.path,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: 220,
                          errorBuilder: (_, __, ___) => Container(
                            height: 220,
                            color: Q.tile,
                            child: const Icon(Icons.image,
                                size: 40, color: Q.label),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: GestureDetector(
                          onTap: () => setState(() => _image = null),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              color: Color(0x992A1D14),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close,
                                size: 14, color: Q.sheet),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),
          const Text('رقم عملية التحويل (اختياري)',
              style: TextStyle(
                  fontFamily: Q.plex, fontSize: 8.4, color: Q.label)),
          const SizedBox(height: 6),
          TextField(
            controller: _refController,
            keyboardType: TextInputType.number,
            textDirection: ui.TextDirection.ltr,
            decoration: InputDecoration(
              filled: true,
              fillColor: Q.sheet,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Q.btnLine),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Q.btnLine),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!,
                style: const TextStyle(
                    fontFamily: Q.plex, fontSize: 9.5, color: Q.fail)),
          ],
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: Q.page,
            border: Border(top: BorderSide(color: Q.barLine)),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: img == null || _busy ? null : _send,
              style: FilledButton.styleFrom(
                backgroundColor: Q.primary,
                disabledBackgroundColor: Q.sheetBorder,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Q.btnText))
                  : const Text('إرسال',
                      style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Q.btnText)),
            ),
          ),
        ),
      ),
    );
  }
}

class ProofReviewScreen extends ConsumerWidget {
  const ProofReviewScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payment = ref.watch(_paymentProvider(requestId)).valueOrNull;
    final config = ref.watch(_configProvider).valueOrNull;
    final hours = _cfg(config, 'proof_hold_hours');
    final whatsapp = _cfg(config, 'whatsapp');

    return Scaffold(
      backgroundColor: Q.page,
      appBar: AppBar(
        backgroundColor: Q.sheet,
        automaticallyImplyLeading: false,
        title: const Text('إرسال التحويل'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Q.dash),
                ),
                child: const Icon(Icons.schedule,
                    size: 24, color: Q.copper),
              ),
              const SizedBox(height: 20),
              const Text('تم رفع التحويل',
                  style: TextStyle(
                      fontFamily: Q.amiri,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Q.ink)),
              const SizedBox(height: 8),
              Text(
                'بنراجع التحويل وبنأكدلك في أقرب وقت، '
                'غالبًا خلال ${hours.isEmpty ? 24 : hours} ساعة',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: Q.plex,
                    fontSize: 11,
                    height: 1.7,
                    color: Q.label),
              ),
              const SizedBox(height: 24),
              _Card(
                child: Column(
                  children: [
                    _SummaryRow(
                        label: 'المبلغ',
                        value: _egp(payment?.amountEgp ?? 0)),
                    const Divider(height: 1, color: Q.rowLine),
                    _SummaryRow(
                        label: 'الطريقة',
                        value: payment?.method == 'vodafone_cash'
                            ? 'فودافون كاش'
                            : payment?.method == 'instapay'
                                ? 'إنستاباي'
                                : 'كاش في الورشة'),
                    const Divider(height: 1, color: Q.rowLine),
                    _SummaryRow(label: 'رقم الطلب', value: requestId),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () => context.pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: Q.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('رجوع للطلب',
                      style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Q.btnText)),
                ),
              ),
              if (whatsapp.isNotEmpty) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse('https://wa.me/$whatsapp'),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: const Text('كلّم الورشة',
                      style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 9,
                          color: Q.primary)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(
                  fontFamily: Q.plex, fontSize: 8.4, color: Q.label)),
          const Spacer(),
          Directionality(
            textDirection: ui.TextDirection.ltr,
            child: Text(value,
                style: const TextStyle(
                    fontFamily: Q.amiri,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Q.ink)),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// S7 — cash at workshop: pick a visit slot
// ---------------------------------------------------------------------------

class WorkshopVisitScreen extends ConsumerStatefulWidget {
  const WorkshopVisitScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<WorkshopVisitScreen> createState() =>
      _WorkshopVisitScreenState();
}

class _WorkshopVisitScreenState extends ConsumerState<WorkshopVisitScreen> {
  DateTime _day = DateTime.now();
  DateTime? _slot;
  bool _busy = false;
  String? _error;
  List<VisitSlot>? _slots;

  String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _loadSlots() async {
    try {
      final slots = await ref
          .read(paymentRepositoryProvider)
          .getVisitSlots(_dayKey(_day));
      if (mounted) setState(() => _slots = slots);
    } catch (_) {
      if (mounted) setState(() => _slots = const []);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadSlots();
  }

  Future<void> _book() async {
    final payment = await ref
        .read(paymentRepositoryProvider)
        .fetchDepositPayment(widget.requestId);
    final slot = _slot;
    if (payment == null || slot == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final booking = await ref.read(paymentRepositoryProvider).bookVisit(
            paymentId: payment.id,
            slotStart: slot,
          );
      ref.invalidate(_paymentProvider(widget.requestId));
      if (mounted) {
        context.pushReplacement(
          '/visit/${widget.requestId}/done?code=${booking.code}'
          '&start=${booking.slotStart.toIso8601String()}'
          '&end=${booking.slotEnd.toIso8601String()}',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().contains('slot_taken')
              ? 'ميعاد الزيارة اتاخد، اختار ميعاد تاني'
              : 'حصلت مشكلة، حاول تاني';
        });
        _loadSlots();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final payment = ref.watch(_paymentProvider(widget.requestId)).valueOrNull;
    final config = ref.watch(_configProvider).valueOrNull;
    final amount = payment?.amountEgp ?? 0;
    final address = _cfg(config, 'workshop_address');
    final hours = _cfg(config, 'workshop_hours');
    final slots = _slots;

    return Scaffold(
      backgroundColor: Q.page,
      appBar: AppBar(
        backgroundColor: Q.sheet,
        title: const Text('كاش في الورشة'),
        iconTheme: const IconThemeData(color: Q.ink),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'بتدفع المقدم كاش لما تيجي الورشة.',
                  style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 11,
                      height: 1.7,
                      color: Q.ink),
                ),
                const SizedBox(height: 12),
                Text(_egp(amount),
                    style: const TextStyle(
                        fontFamily: Q.amiri,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Q.primary)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('العنوان',
                    style: TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 8.4,
                        color: Q.label)),
                const SizedBox(height: 4),
                Text(address.isEmpty ? '—' : address,
                    style: const TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 11,
                        color: Q.ink)),
                if (address.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => launchUrl(
                      Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}'),
                      mode: LaunchMode.externalApplication,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Q.primary,
                      side: const BorderSide(color: Q.btnLine),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text('افتح في الخرائط',
                        style: TextStyle(
                            fontFamily: Q.plex, fontSize: 11)),
                  ),
                ],
                if (hours.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('مواعيد الورشة',
                      style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 8.4,
                          color: Q.label)),
                  const SizedBox(height: 4),
                  Text(hours,
                      style: const TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 9,
                          color: Q.label)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('اختر ميعاد الزيارة',
                    style: TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Q.ink)),
                const SizedBox(height: 12),
                // Next 7 days strip
                SizedBox(
                  height: 56,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 7,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final d = DateTime.now().add(Duration(days: i));
                      final sel = _sameDay(d, _day);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _day = d;
                            _slot = null;
                            _slots = null;
                          });
                          _loadSlots();
                        },
                        child: Container(
                          width: 64,
                          height: 56,
                          decoration: BoxDecoration(
                            color: sel ? Q.primary : Q.tile,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                DateFormat('EEEE', 'ar').format(d),
                                style: TextStyle(
                                  fontFamily: Q.plex,
                                  fontSize: 8.4,
                                  color: sel ? Q.btnText : Q.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${d.day}/${d.month}',
                                style: TextStyle(
                                  fontFamily: Q.amiri,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: sel ? Q.btnText : Q.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                if (slots == null)
                  const Center(
                      child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ))
                else if (slots.isEmpty)
                  const Text('مفيش مواعيد متاحة في اليوم ده',
                      style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 8.8,
                          color: Q.quiet))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in slots)
                        _SlotChip(
                          slot: s,
                          selected: _slot == s.start,
                          onTap: s.available
                              ? () => setState(() => _slot = s.start)
                              : null,
                        ),
                    ],
                  ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: Q.plex, fontSize: 9.5, color: Q.fail)),
          ],
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: Q.page,
            border: Border(top: BorderSide(color: Q.barLine)),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: _slot == null || _busy ? null : _book,
              style: FilledButton.styleFrom(
                backgroundColor: Q.primary,
                disabledBackgroundColor: Q.sheetBorder,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Q.btnText))
                  : const Text('تأكيد الزيارة',
                      style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Q.btnText)),
            ),
          ),
        ),
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.slot,
    required this.selected,
    required this.onTap,
  });

  final VisitSlot slot;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('h:mm a', 'en').format(slot.start);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected
              ? Q.primary
              : slot.available
                  ? Q.tile
                  : Q.page,
          borderRadius: BorderRadius.circular(999),
          border: slot.available && !selected
              ? Border.all(color: Q.dash, style: BorderStyle.solid)
              : null,
        ),
        child: Center(
          child: Directionality(
            textDirection: ui.TextDirection.ltr,
            child: Text(
              time,
              style: TextStyle(
                fontFamily: Q.amiri,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selected
                    ? Q.btnText
                    : slot.available
                        ? Q.ink
                        : Q.quiet,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// S8 — visit confirmed
// ---------------------------------------------------------------------------

class VisitConfirmedScreen extends ConsumerWidget {
  const VisitConfirmedScreen({
    super.key,
    required this.requestId,
    required this.code,
    required this.startIso,
    required this.endIso,
  });

  final String requestId;
  final String code;
  final String startIso;
  final String endIso;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final start = DateTime.tryParse(startIso)?.toLocal();
    final end = DateTime.tryParse(endIso)?.toLocal();
    final config = ref.watch(_configProvider).valueOrNull;
    final address = _cfg(config, 'workshop_address');
    final whatsapp = _cfg(config, 'whatsapp');

    Widget row(String label, String value, {bool ltr = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Text(label,
                style: const TextStyle(
                    fontFamily: Q.plex, fontSize: 8.4, color: Q.label)),
            const Spacer(),
            Directionality(
              textDirection:
                  ltr ? ui.TextDirection.ltr : ui.TextDirection.rtl,
              child: Text(value,
                  style: const TextStyle(
                      fontFamily: Q.amiri,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Q.ink)),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Q.page,
      appBar: AppBar(
        backgroundColor: Q.sheet,
        automaticallyImplyLeading: false,
        title: const Text('تم تأكيد الزيارة'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 24),
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Q.ok),
              ),
              child: const Icon(Icons.check, size: 28, color: Q.ok),
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text('تم تأكيد الزيارة',
                style: TextStyle(
                    fontFamily: Q.amiri,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Q.ink)),
          ),
          const SizedBox(height: 24),
          _Card(
            child: Column(
              children: [
                if (start != null)
                  row('اليوم', DateFormat('EEEE d MMMM y', 'ar').format(start)),
                if (start != null && end != null)
                  row('الساعة',
                      '${DateFormat('h:mm a', 'en').format(start)} - ${DateFormat('h:mm a', 'en').format(end)}',
                      ltr: true),
                if (address.isNotEmpty) row('العنوان', address),
                row('رقم الحجز', code, ltr: true),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.event, size: 18),
              label: const Text('أضف للتقويم',
                  style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Q.btnText)),
              style: FilledButton.styleFrom(
                backgroundColor: Q.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: () => context.pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: Q.primary,
                side: const BorderSide(color: Q.btnLine),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('رجوع للطلب',
                  style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 14,
                      color: Q.primary)),
            ),
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              style: const TextStyle(
                  fontFamily: Q.plex, fontSize: 8.8, color: Q.quiet),
              children: [
                const TextSpan(text: 'لو محتاج تغيّر الميعاد، كلّمنا على '),
                TextSpan(
                  text: 'واتساب',
                  style: const TextStyle(
                      color: Q.primary, fontWeight: FontWeight.w700),
                  recognizer: whatsapp.isEmpty
                      ? null
                      : (TapGestureRecognizer()
                        ..onTap = () => launchUrl(
                              Uri.parse('https://wa.me/$whatsapp'),
                              mode: LaunchMode.externalApplication,
                            )),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
