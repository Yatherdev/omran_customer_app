import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/workshop_info.dart';
import '../../../data/journey_repository.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/live_refresh.dart';
import 'journey_shared.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import 'contract_sign_view.dart';
import '../../../widgets/app_refresh.dart';
import 'contract_terms_screen.dart';
import 'contract_mappers.dart';
import 'order_contract_controller.dart';
import '../../../core/json_num.dart';

/// /order/:id/contract — deal facts + signature.
class OrderContractScreen extends ConsumerStatefulWidget {
  const OrderContractScreen({super.key, required this.requestId});
  final String requestId;

  @override
  ConsumerState<OrderContractScreen> createState() =>
      _OrderContractScreenState();
}

class _OrderContractScreenState extends ConsumerState<OrderContractScreen> {
  bool get _busy =>
      ref.watch(orderContractFlowProvider(widget.requestId)).busy;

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
    final error = await ref
        .read(orderContractFlowProvider(widget.requestId).notifier)
        .sign(signatureName);
    if (!mounted) return;
    showOmranToast(context, error ?? 'تم توقيع العقد');
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(orderContractProvider(widget.requestId));
    return LiveRefresh(
      specs: [
        ('order_contracts', 'request_id', widget.requestId),
        ('requests', 'id', widget.requestId),
      ],
      onEvent: () => ref.invalidate(orderContractProvider(widget.requestId)),
      child: Scaffold(
        // رقم العقد بيظهر مرة واحدة جوه كارت العقد، مش في الهيدر كمان.
        appBar: const JourneyAppBar(title: 'توقيع العقد'),
        body: AppRefresh(
          onRefresh: () => refreshAll(ref, <ProviderOrFamily>[
            orderContractProvider(widget.requestId),
          ]),
          child: snap.when(
          loading: () => AppLoadingBar(
            label: 'بنحمّل العقد…',
            onRetry: () => ref.invalidate(orderContractProvider(widget.requestId)),
          ),
          error: (_, __) => AppErrorState(
            title: 'مش قادرين نحمّل العقد',
            onRetry: () => ref.invalidate(orderContractProvider(widget.requestId)),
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
      lines: contractLines(c),
      total: formatNumberAr(asNum(c['total_egp'])!),
      payments: contractPayments(c),
      stats: contractStats(c),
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
