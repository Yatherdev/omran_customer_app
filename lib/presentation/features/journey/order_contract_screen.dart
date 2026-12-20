import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../core/workshop_info.dart';
import '../../../core/payment_names.dart';
import '../../../data/journey_repository.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/live_refresh.dart';
import 'contract_payments.dart';
import 'journey_shared.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';

final _contractProvider = FutureProvider.family<Map<String, dynamic>, String>((
  ref,
  id,
) {
  ref.watch(realtimeDbTickProvider);
  return ref.watch(journeyRepositoryProvider).contract(id);
});

/// اسم الدفعة ووقتها — نفس اللي شاشة الدفعات بتقوله.
String _paymentTitle(Map<String, dynamic> p) {
  final kind = p['kind'] as String? ?? '';
  final stage = paymentKindStage(kind);
  final title = paymentKindTitle(kind);
  return stage.isEmpty ? title : '$title · $stage';
}

/// صفوف «تفاصيل العقد»: كل صف بيظهر بس لو له قيمة حقيقية.
/// صفر مش قيمة: مفيش «٠ ج.م» ولا «يوم» من غير رقم.
List<Widget> _factRows(Map<dynamic, dynamic> c) {
  final rows = <(String, String, bool)>[];

  final product = (c['product_line'] as String? ?? '').trim();
  if (product.isNotEmpty) rows.add(('المنتج', product, false));

  final total = c['total_egp'] as num?;
  if (total != null && total > 0) rows.add(('الإجمالي', formatEgp(total), true));

  for (final p in contractPaymentRows(c)) {
    final amount = p['amount_egp'] as num?;
    if (amount == null || amount <= 0) continue;
    final state = p['state'] == null ? '' : _paymentState(p);
    rows.add((
      _paymentTitle(p),
      state.isEmpty ? formatEgp(amount) : '${formatEgp(amount)} · $state',
      state == 'مدفوعة',
    ));
  }

  final lead = c['lead_days'] as num?;
  if (lead != null && lead > 0) {
    rows.add(('مدة التنفيذ', '${formatCountAr(lead)} يوم عمل', false));
  }

  final offerNumber = (c['offer_number'] as String? ?? '').trim();
  if (offerNumber.isNotEmpty) {
    rows.add(('رقم العرض', ltrIsolate(offerNumber), false));
  }

  final delivery = formatDateAr(c['delivery_date'] as String?);
  if (delivery.isNotEmpty) rows.add(('التسليم المتوقع', delivery, false));

  final warranty = c['warranty_months'] as num?;
  final warrantyText = (c['warranty_text'] as String? ?? '').trim();
  if (warranty != null && warranty > 0) {
    rows.add(('الضمان', '${formatCountAr(warranty)} شهر على التصنيع', false));
  } else if (warrantyText.isNotEmpty) {
    // الضمان مكتوب نص في العرض («٣ سنوات») — بنعرضه زي ما هو.
    rows.add(('الضمان', warrantyText, false));
  }

  final repl = c['replacement_days'] as num?;
  if (repl != null && repl > 0) {
    rows.add(('الاستبدال', '${formatCountAr(repl)} يوم', false));
  }

  return <Widget>[
    for (var i = 0; i < rows.length; i++)
      FactRow(
        label: rows[i].$1,
        value: rows[i].$2,
        amount: rows[i].$3,
        valueColor: rows[i].$3 && rows[i].$1 != 'الإجمالي'
            ? AppColors.heading
            : null,
        last: i == rows.length - 1,
      ),
  ];
}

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
      if (mounted) showOmranToast(context, 'حصلت مشكلة، جرّب تاني.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
        appBar: JourneyAppBar(
          title: 'توقيع العقد',
          reference: snap.value?['contract']?['number'] as String?,
        ),
        body: snap.when(
          loading: () => const Center(child: CircularProgressIndicator()),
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
    final ready = c != null && (c['total_egp'] as num?) != null;

    if (!ready) {
      return ListView(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('العقد لسه بيتجهّز', style: AppText.of(context).section),
                const SizedBox(height: AppSpace.x2),
                Text(
                  'أول ما الورشة تجهّز العقد هيظهر هنا وتقدر توقّعه من التطبيق.',
                  style: AppText.of(
                    context,
                  ).bodyMedium.copyWith(color: AppColors.muted, height: 1.7),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final signed = c['signed_at'] != null;
    final issued = formatDateAr(c['issued_at'] as String?);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.screenPadding),
            children: [
              Row(
                children: [
                  JourneyChip(
                    label: signed ? 'اتوقّع' : 'جاهز للتوقيع',
                    fg: signed ? AppColors.success : AppColors.accent,
                    bg: signed ? AppColors.successTint : AppColors.cardTop,
                  ),
                  const Spacer(),
                  // رقم العقد فوق والتاريخ تحته: مفيش فاصل معلّق في آخر
                  // السطر، والتاريخ ما بيتقسمش.
                  // رقم العقد ظاهر مرة واحدة في الهيدر، فاللي هنا التاريخ بس.
                  if (issued.isNotEmpty)
                    Flexible(
                      child: Text(
                        issued,
                        textAlign: TextAlign.end,
                        style: AppText.of(
                          context,
                        ).tiny.copyWith(color: AppColors.disabledText),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.x3),
              // parties
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    _PartyRow(
                      name: workshopName.isEmpty
                          ? WorkshopInfo.name
                          : workshopName,
                      sub: 'الورشة',
                      pill: 'الطرف الأول',
                    ),
                    _PartyRow(
                      name: data['customer_name'] as String? ?? '',
                      sub: 'العميل · ${data['customer_phone'] ?? ''}',
                      pill: 'الطرف التاني',
                      last: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.x3),
              // facts
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 2,
                ),
                child: Column(
                  children: [
                    // اللي مش في البيانات مايظهرش: مفيش صف فاضي ولا «٠ ج.م».
                    ..._factRows(c),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.x3),
              // terms
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cardTop,
                  border: Border.all(color: AppColors.rowLine),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('٣ بنود مهمة ليك', style: AppText.of(context).section),
                    const SizedBox(height: AppSpace.x2),
                    _term(context, 'السعر شامل الخامات والتشطيب والتركيب'),
                    _term(context, 'الإنتاج بيبدأ بعد استلام الدفعة الأولى'),
                    _term(
                      context,
                      'لو فيه عيب في التصنيع بنستبدل أو نصلح مجانًا',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.x3),
              SignatureTarget(
                signedName: signed ? c['signature_name'] as String? : null,
                signedLine: signed
                    ? '${formatDateAr(c['signed_at'] as String?)} · ${c['signature_device'] ?? ''}'
                    : null,
                onTap: onSign,
              ),
              const SizedBox(height: AppSpace.x3),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('بعد التوقيع', style: AppText.of(context).section),
                    const SizedBox(height: AppSpace.x2),
                    _step(
                      context,
                      '١',
                      'إيصال الدفعة الأولى هيوصلك على واتساب',
                    ),
                    _step(context, '٢', 'طلبك هيدخل جدول الورشة'),
                    _step(context, '٣', 'هتتابع كل مرحلة بالصور والتواريخ'),
                  ],
                ),
              ),
            ],
          ),
        ),
        JourneyActionBar(
          children: [
            if (signed)
              Expanded(
                flex: 3,
                child: AppButton(
                  label: 'الإنتاج والتسليم',
                  onPressed: () => context.push('/order/$requestId/production'),
                ),
              )
            else ...[
              Expanded(
                flex: 3,
                child: AppButton(
                  label: 'توقيع العقد',
                  loading: busy,
                  onPressed: onSign,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppButtonSecondary(
                  label: 'اقرأ العقد',
                  onPressed: () => _showTerms(context, c['terms']),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _term(BuildContext context, String t) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      '· $t',
      style: AppText.of(
        context,
      ).caption.copyWith(color: AppColors.muted, height: 1.85),
    ),
  );

  Widget _step(BuildContext context, String n, String t) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          n,
          style: AppText.of(
            context,
          ).tiny.copyWith(fontWeight: FontWeight.w700, color: AppColors.accent),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            t,
            style: AppText.of(
              context,
            ).caption.copyWith(color: AppColors.muted, height: 1.6),
          ),
        ),
      ],
    ),
  );

  void _showTerms(BuildContext context, dynamic terms) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        builder: (_, controller) => Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('بنود العقد', style: AppText.of(context).section),
            ),
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Text(
                    terms as String? ?? '—',
                    style: AppText.of(
                      context,
                    ).bodyMedium.copyWith(color: AppColors.body, height: 1.8),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PartyRow extends StatelessWidget {
  const _PartyRow({
    required this.name,
    required this.sub,
    required this.pill,
    this.last = false,
  });
  final String name;
  final String sub;
  final String pill;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.rowLine)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppText.of(context).caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.heading,
                  ),
                ),
                Text(
                  sub,
                  style: AppText.of(
                    context,
                  ).tiny.copyWith(color: AppColors.disabledText),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.cardTop,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Text(
              pill,
              style: AppText.of(context).tiny.copyWith(color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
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
                style: AppText.of(context).section,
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
