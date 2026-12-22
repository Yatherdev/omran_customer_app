import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../core/workshop_info.dart';
import '../../../core/payment_names.dart';
import '../../../data/journey_repository.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/live_refresh.dart';
import 'journey_shared.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import 'contract_sign_view.dart';
import '../../../widgets/omran_surfaces.dart';
import '../quote_doc/quote_document.dart';
import '../../../widgets/app_refresh.dart';
import 'contract_terms_screen.dart';
import '../../../core/json_num.dart';

final _contractProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((
  ref,
  id,
) {
  ref.watch(realtimeDbTickProvider);
  return ref.watch(journeyRepositoryProvider).contract(id);
});

/// اسم الدفعة — والشرط بيقعد سطر تحته، مش على نفس السطر.
String _paymentTitle(Map<String, dynamic> p) =>
    paymentKindTitle(p['kind'] as String? ?? '');


String _paymentState(Map<String, dynamic> p) {
  switch (p['state'] as String?) {
    case 'paid':
      return 'مدفوعة';
    case 'under_review':
      return 'بانتظار التأكيد';
    case 'rejected':
      return 'محتاج ترفع تاني';
    case 'unknown':
      return 'اتأكد من صفحة الدفعات';
    default:
      return p['due_now'] == true ? 'مستحقة' : 'مش مستحقة';
  }
}

/// اسم التوقيع اللي بيتسجل على العقد: المسافات الزايدة بتتشال، والفاضي
/// مش توقيع. العقد بيتبعت بالاسم ده — مش باسم العميل من البروفايل، اللي
/// ممكن يكون فاضي أصلاً.
String? validateSignatureName(String? raw) {
  final name = (raw ?? '').trim();
  return name.isEmpty ? null : name;
}

/// /order/:id/contract — deal facts + signature.
class OrderContractScreen extends ConsumerStatefulWidget {
  const OrderContractScreen({super.key, required this.requestId});
  final String requestId;

  @override
  ConsumerState<OrderContractScreen> createState() =>
      _OrderContractScreenState();
}

class _OrderContractScreenState extends ConsumerState<OrderContractScreen> {
  bool _busy = false;

  Future<void> _sign(Map<dynamic, dynamic> data) async {
    final name = (data['customer_name'] as String? ?? '').trim();
    // الشيت بيرجّع الاسم اللي العميل كتبه — مش true بس.
    final typed = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _SignSheet(initialName: name),
    );
    if (typed == null || !mounted) return;
    final signatureName = validateSignatureName(typed);
    if (signatureName == null) {
      showOmranToast(context, 'اكتب الاسم اللي هيظهر على العقد');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(journeyRepositoryProvider)
          .signContract(widget.requestId, signatureName, 'android-app');
      ref.invalidate(_contractProvider(widget.requestId));
      if (mounted) showOmranToast(context, 'تم توقيع العقد');
    } catch (e) {
      logError('order_contract_screen._sign', e);
      if (mounted) showOmranToast(context, _signError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// سبب فشل التوقيع زي ما رجع من السيرفر — مش «حصلت مشكلة» اللي مش
  /// بتقول حاجة.
  String _signError(Object e) {
    final raw = e is PostgrestException ? e.message : e.toString();
    switch (raw) {
      case 'err_no_offer':
        return 'مفيش عرض سعر معتمد للطلب، فمش قادرين نجهّز العقد.';
      case 'err_no_contract':
        return 'العقد لسه ما اتصدرش للطلب ده.';
      case 'forbidden':
        return 'مش مسموح بتوقيع العقد من الحساب ده.';
    }
    if (e is SocketException || raw.contains('SocketException')) {
      return 'مش قادرين نوصل للسيرفر. اتأكد من النت وجرّب تاني.';
    }
    if (e is AuthException) return 'الجلسة انتهت. سجّل دخول تاني.';
    // النص الخام بيتسجل في اللوج (فوق) ومش بيوصل للعميل.
    return 'مش قادرين نوقّع العقد دلوقتي. جرّب تاني، ولو فضلت المشكلة كلّمنا.';
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(_contractProvider(widget.requestId));
    return LiveRefresh(
      specs: [
        ('order_contracts', 'request_id', widget.requestId),
        ('requests', 'id', widget.requestId),
      ],
      onEvent: () => ref.invalidate(_contractProvider(widget.requestId)),
      child: Scaffold(
        // رقم العقد بيظهر مرة واحدة جوه كارت العقد، مش في الهيدر كمان.
        appBar: const JourneyAppBar(title: 'توقيع العقد'),
        body: AppRefresh(
          onRefresh: () => refreshAll(ref, <ProviderOrFamily>[
            _contractProvider(widget.requestId),
          ]),
          child: snap.when(
          loading: () => const AppLoadingBar(),
          error: (_, __) => AppErrorState(
            title: 'مش قادرين نحمّل العقد',
            onRetry: () => ref.invalidate(_contractProvider(widget.requestId)),
          ),
          data: (d) => _ContractBody(
            data: d,
            requestId: widget.requestId,
            workshopName:
                ref.watch(workshopNameProvider).valueOrNull ??
                WorkshopInfo.name,
            busy: _busy,
            onSign: () => _sign(d),
          ),
        ),
        ),
      ),
    );
  }
}

class _ContractBody extends StatelessWidget {
  const _ContractBody({
    required this.data,
    required this.requestId,
    required this.workshopName,
    required this.busy,
    required this.onSign,
  });
  final Map<String, dynamic> data;
  final String requestId;
  final String workshopName;
  final bool busy;
  final VoidCallback onSign;

  @override
  Widget build(BuildContext context) {
    final c = data['contract'] as Map?;

    // عقد لسه متكوّنش: الدالة بترجّع غلاف بالرقم وباقي الحقول فاضية. الشاشة
    // بتعرض «لسه بيتجهّز» بدل صفوف فاضية أو «٠ ج.م».
    final ready = c != null && asNum(c['total_egp']) != null;

    if (!ready) {
      return ListView(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('العقد لسه بيتجهّز', style: AppPrint.of(context).title.copyWith(color: AppColors.heading)),
                const SizedBox(height: AppSpace.x2),
                Text(
                  'أول ما الورشة تجهّز العقد هيظهر هنا وتقدر توقّعه من التطبيق.',
                  style: AppPrint.of(context)
                      .body
                      .copyWith(color: AppColors.muted, height: 1.7),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final signed = c['signed_at'] != null;

    return ContractSignView(
      number: (c['number'] as String? ?? '').trim().isEmpty
          ? '${data['order_number'] ?? ''}'
          : c['number'] as String,
      workshopName: workshopName,
      customerName: data['customer_name'] as String? ?? '',
      customerPhone: data['customer_phone'] as String?,
      issuedLabel: formatDateAr(c['issued_at'] as String?),
      deliveryLabel: formatDateAr(c['delivery_date'] as String?),
      quoteRef: c['offer_number'] as String?,
      lines: _lines(c),
      total: formatNumberAr(asNum(c['total_egp'])!),
      payments: _paymentRows(c),
      stats: _stats(c),
      afterSign: const [
        OmranAfterStep(title: 'إيصال الدفعة الأولى هيوصلك على واتساب'),
        OmranAfterStep(title: 'طلبك هيدخل جدول الورشة'),
        OmranAfterStep(title: 'هتتابع كل مرحلة بالصور والتواريخ'),
      ],
      signed: signed,
      signedName: signed ? c['signature_name'] as String? : null,
      signedLine: signed
          ? '${formatDateAr(c['signed_at'] as String?)} · ${c['signature_device'] ?? ''}'
          : null,
      busy: busy,
      onRead: () => _showTerms(
        context,
        c['terms'],
        data['order_number'] as String?,
      ),
      onSign: onSign,
    );
  }

  /// «اقرأ العقد»: صفحة شروط كاملة بنفس نص العقد.
  void _showTerms(BuildContext context, dynamic terms, String? orderNumber) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ContractTermsScreen(
          terms: terms as String? ?? '',
          orderNumber: orderNumber,
        ),
      ),
    );
  }

  /// بنود الملخص من بنود العرض — اللي ملهوش مبلغ أو كمية بيتشال.
  List<OmranContractLine> _lines(Map<dynamic, dynamic> c) {
    final raw = (c['lines'] as List?) ?? const [];
    return <OmranContractLine>[
      for (final it in raw.whereType<Map<dynamic, dynamic>>())
        OmranContractLine(
          title: (it['title'] as String? ?? '').trim(),
          // الكمية الصحيحة تطلع «١» مش «١٫٠».
          qty: asNum(it['qty']) != null && asNum(it['qty'])! > 0
              ? (asNum(it['qty'])! == asNum(it['qty'])!.roundToDouble()
                  ? formatNumberAr(asNum(it['qty'])!)
                  : formatNumberAr(asNum(it['qty'])!, decimals: 1))
              : null,
          // الرقم لوحده — «ج.م» مكتوبة مرة واحدة في عنوان العمود.
          amount: asNum(it['amount']) != null && asNum(it['amount'])! > 0
              ? formatNumberAr(asNum(it['amount'])!)
              : null,
        ),
    ].where((l) => l.title.isNotEmpty).toList();
  }

  /// صفوف الدفعات: المبلغ والنسبة والحالة من الرد، واللي ملهوش مبلغ بيتشال.
  List<OmranContractPayment> _paymentRows(Map<dynamic, dynamic> c) {
    final raw = (c['payments'] as List?) ?? const [];
    return <OmranContractPayment>[
      for (final p in raw.whereType<Map<dynamic, dynamic>>())
        if (asNum(p['amount_egp']) != null && asNum(p['amount_egp'])! > 0)
          OmranContractPayment(
            title: _paymentTitle(Map<String, dynamic>.from(p)),
            note: paymentKindStage(p['kind'] as String? ?? '').isEmpty
                ? null
                : paymentKindStage(p['kind'] as String? ?? ''),
            amount: formatNumberAr(asNum(p['amount_egp'])!),
            percent: asNum(p['percent']) != null
                ? quotePercentAr(asNum(p['percent'])!)
                : null,
            state: p['state'] == null ? 'لسه' : _paymentState(Map<String, dynamic>.from(p)),
            tone: _paymentState(Map<String, dynamic>.from(p)) == 'مدفوعة'
                ? OmranPillTone.success
                : OmranPillTone.warm,
          ),
    ];
  }

  /// خانات الأرقام: مدة التنفيذ والضمان والاستبدال — اللي مش في البيانات بيتشال.
  List<OmranContractStat> _stats(Map<dynamic, dynamic> c) {
    final out = <OmranContractStat>[];
    final lead = asNum(c['lead_days']);
    if (lead != null && lead > 0) {
      out.add(OmranContractStat(
          value: formatCountAr(lead), label: 'يوم تنفيذ'));
    }
    final w = asNum(c['warranty_months']);
    final wt = (c['warranty_text'] as String? ?? '').trim();
    if (w != null && w > 0) {
      out.add(OmranContractStat(
          value: formatCountAr(w), label: 'شهر ضمان'));
    } else if (wt.isNotEmpty) {
      out.add(OmranContractStat(value: wt, label: 'ضمان'));
    }
    final r = asNum(c['replacement_days']);
    if (r != null && r > 0) {
      out.add(OmranContractStat(
          value: formatCountAr(r), label: 'يوم استبدال'));
    }
    return out;
  }

}


class _SignSheet extends StatefulWidget {
  const _SignSheet({required this.initialName});
  final String initialName;

  @override
  State<_SignSheet> createState() => _SignSheetState();
}

class _SignSheetState extends State<_SignSheet> {
  late final TextEditingController _ctrl = TextEditingController(
    text: widget.initialName,
  );
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          // المحتوى بيسكرول: الكيبورد بياكل نص الشاشة، فالشيت مابيطلعش
          // بره الشاشة ولا يعمل overflow.
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.hairline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'تأكيد التوقيع',
                textAlign: TextAlign.center,
                style: AppPrint.of(context).title.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _ctrl,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _confirm(),
                decoration: const InputDecoration(
                  labelText: 'الاسم اللي هيظهر على العقد',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: AppText.of(
                    context,
                  ).caption.copyWith(color: AppColors.danger),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'بالتوقيع إنت موافق على بنود العقد',
                style: AppText.of(
                  context,
                ).caption.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              AppButton(label: 'وقّع العقد', onPressed: _confirm),
            ],
          ),
          ),
        ),
      ),
    );
  }

  /// التوقيع بيرجع الاسم المكتوب للشاشة، والفاضي بيوقف هنا بخطأ ظاهر.
  void _confirm() {
    final name = validateSignatureName(_ctrl.text);
    if (name == null) {
      setState(() => _error = 'اكتب اسمك زي ما تحب يظهر على العقد');
      return;
    }
    Navigator.of(context).pop(name);
  }
}
