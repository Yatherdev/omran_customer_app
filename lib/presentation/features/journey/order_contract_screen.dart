import 'package:flutter/material.dart';
import '../../../core/count_forms.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/json_num.dart';
import '../../../core/workshop_info.dart';
import '../../../data/journey_repository.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_refresh.dart';
import '../../../widgets/live_refresh.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import 'contract_document.dart';
import 'contract_mappers.dart';
import 'journey_shared.dart';
import 'order_contract_controller.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/app_failure.dart';

/// /order/:id/contract — العقد كورقة مطبوعة + التوقيع.
///
/// الطلب اللي فيه أكتر من وحدة ليه أكتر من عقد، فالشاشة بتعرض الوحدات
/// الأول والعميل يختار، وبعدها يقرا العقد ويوقّعه.
class OrderContractScreen extends ConsumerStatefulWidget {
  const OrderContractScreen({super.key, required this.requestId});
  final String requestId;

  @override
  ConsumerState<OrderContractScreen> createState() =>
      _OrderContractScreenState();
}

class _OrderContractScreenState extends ConsumerState<OrderContractScreen> {
  /// الوحدة المختارة لما الطلب فيه أكتر من عقد.
  String? _contractId;

  bool get _busy => ref.watch(orderContractFlowProvider(widget.requestId)).busy;

  Future<void> _sign(String? contractId) async {
    final name = '';
    // الشيت بيرجّع الاسم اللي العميل كتبه — مش true بس.
    final typed = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _SignSheet(initialName: name),
    );
    if (typed == null || !mounted) return;
    final signatureName = validateSignatureName(typed);
    if (signatureName == null) {
      showOmranToast(
        context,
        AppLocalizations.of(context).contractSignNameHint,
      );
      return;
    }
    final error = await ref
        .read(orderContractFlowProvider(widget.requestId).notifier)
        .sign(
          signatureName,
          l10n: AppLocalizations.of(context),
          contractId: contractId,
        );
    if (!mounted) return;
    showOmranToast(
      context,
      error ?? AppLocalizations.of(context).contractSignedToast,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final key = (widget.requestId, _contractId);
    final snap = ref.watch(orderContractDocProvider(key));
    return LiveRefresh(
      specs: [
        ('order_contracts', 'request_id', widget.requestId),
        ('requests', 'id', widget.requestId),
      ],
      onEvent: () => ref.invalidate(orderContractDocProvider(key)),
      child: Scaffold(
        appBar: JourneyAppBar(title: l10n.contract),
        body: AppRefresh(
          onRefresh: () => refreshAll(ref, <ProviderOrFamily>[
            orderContractDocProvider(key),
          ]),
          child: snap.when(
            loading: () => AppLoadingBar(
              label: AppLocalizations.of(context).loadingContract,
              onRetry: () => ref.invalidate(orderContractDocProvider(key)),
            ),
            error: (e, __) => AppErrorState(
              failure: failureFrom(e, operation: 'load_contract'),
              title: AppLocalizations.of(context).cannotLoadContract,
              onRetry: () => ref.invalidate(orderContractDocProvider(key)),
            ),
            data: (d) {
              final contracts = (d['contracts'] as List?) ?? const [];
              final multiple = d['multiple'] == true || contracts.length > 1;
              if (multiple && _contractId == null) {
                return ContractRoomPicker(
                  contracts: contracts,
                  orderNumber: (d['order_number'] as String? ?? '').trim(),
                  onPick: (id) => setState(() => _contractId = id),
                );
              }
              return _ContractPage(
                data: d,
                contractId: _contractId,
                busy: _busy,
                multiple: multiple,
                onBackToRooms: multiple
                    ? () => setState(() => _contractId = null)
                    : null,
                onSign: () => _sign(_contractId),
                workshopName:
                    ref.watch(workshopNameProvider).valueOrNull ??
                    WorkshopInfo.name,
              );
            },
          ),
        ),
      ),
    );
  }
}

/// اختيار الوحدة لما الطلب فيه أكتر من عقد.
class ContractRoomPicker extends StatelessWidget {
  const ContractRoomPicker({
    super.key,
    required this.contracts,
    required this.orderNumber,
    required this.onPick,
  });

  final List<dynamic> contracts;
  final String orderNumber;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpace.screenPadding),
      children: [
        Text(
          AppLocalizations.of(context).countUnits(
            contracts.length,
            AppFormats.of(AppLocalizations.of(context).localeName),
          ),
          style: AppPrint.of(context).title.copyWith(color: AppColors.heading),
        ),
        const SizedBox(height: AppSpace.x2),
        Text(
          AppLocalizations.of(context).pickUnitForContract,
          style: AppPrint.of(
            context,
          ).body.copyWith(color: AppColors.muted, height: 1.7),
        ),
        const SizedBox(height: AppSpace.x4),
        for (final raw in contracts.whereType<Map<dynamic, dynamic>>())
          _RoomRow(
            contract: Map<String, dynamic>.from(raw),
            onTap: () => onPick(raw['id'] as String),
          ),
      ],
    );
  }
}

class _RoomRow extends StatelessWidget {
  const _RoomRow({required this.contract, required this.onTap});

  final Map<String, dynamic> contract;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final signed = contract['signed_at'] != null;
    final room = (contract['room_name'] as String? ?? '').trim();
    final number = (contract['number'] as String? ?? '').trim();
    final total = asNum(contract['total_egp']);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.x2),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.row),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.row),
          child: Container(
            padding: const EdgeInsets.all(AppSpace.x3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.row),
              border: Border.all(color: AppColors.sheetBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        room.isEmpty
                            ? AppLocalizations.of(context).contractWord
                            : room,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppPrint.of(
                          context,
                        ).title.copyWith(color: AppColors.heading),
                      ),
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        number.isEmpty ? '' : ltrIsolate(number),
                        style: AppText.of(
                          context,
                        ).caption.copyWith(color: AppColors.quietText),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatEgp(total),
                      style: AppPrint.of(
                        context,
                      ).title.copyWith(color: AppColors.primary),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      signed
                          ? AppLocalizations.of(context).signedWord
                          : AppLocalizations.of(context).waitingYourSignature,
                      style: AppText.of(context).caption.copyWith(
                        color: signed
                            ? AppColors.success
                            : AppColors.brandOrange,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// صفحة العقد: الورقة في النص، وتحتها فعل التوقيع.
class _ContractPage extends StatelessWidget {
  const _ContractPage({
    required this.data,
    required this.contractId,
    required this.busy,
    required this.multiple,
    required this.onBackToRooms,
    required this.onSign,
    required this.workshopName,
  });

  final Map<String, dynamic> data;
  final String? contractId;
  final bool busy;
  final bool multiple;
  final VoidCallback? onBackToRooms;
  final VoidCallback onSign;
  final String workshopName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = data['contract'] as Map?;
    final ready = c != null && asNum(c['total_egp']) != null;

    if (!ready) {
      return ListView(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        children: [
          Text(
            l10n.contractPreparing,
            style: AppPrint.of(
              context,
            ).title.copyWith(color: AppColors.heading),
          ),
          const SizedBox(height: AppSpace.x2),
          Text(
            l10n.contractPreparingDetails,
            style: AppPrint.of(
              context,
            ).body.copyWith(color: AppColors.muted, height: 1.7),
          ),
        ],
      );
    }

    final doc = ContractDocumentData.fromApi(
      data,
      l10n: l10n,
      companyName: workshopName,
    );
    final signed = doc.signed;

    return LayoutBuilder(
      builder: (ctx, box) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpace.s12, AppSpace.s12, AppSpace.s12, AppSpace.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onBackToRooms != null) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: onBackToRooms,
                  child: Text(AppLocalizations.of(context).allUnits),
                ),
              ),
              const SizedBox(height: AppSpace.s4),
            ],
            _sheetBox(doc, box.maxWidth - 24),
            const SizedBox(height: AppSpace.s16),
            if (signed)
              Text(
                AppLocalizations.of(context).contractSignedCopySaved,
                textAlign: TextAlign.center,
                style: AppText.of(
                  context,
                ).caption.copyWith(color: AppColors.success),
              )
            else
              AppButton(
                label: busy
                    ? AppLocalizations.of(context).signingNow
                    : AppLocalizations.of(context).signContract,
                onPressed: busy ? null : onSign,
              ),
          ],
        ),
      ),
    );
  }

  /// الورقة: عرضها ثابت بتصميمها، في نص الشاشة، وبتصغّر لو الشاشة أضيق.
  Widget _sheetBox(ContractDocumentData doc, double maxWidth) {
    const designWidth = kContractDocDesignWidth;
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
              child: ContractDocument(data: doc),
            ),
          ),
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
          padding: const EdgeInsets.all(AppSpace.s16),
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
                const SizedBox(height: AppSpace.s12),
                Text(
                  AppLocalizations.of(context).confirmSignature,
                  textAlign: TextAlign.center,
                  style: AppPrint.of(
                    context,
                  ).title.copyWith(color: AppColors.heading),
                ),
                const SizedBox(height: AppSpace.s8),
                TextField(
                  controller: _ctrl,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _confirm(),
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(
                      context,
                    ).contractSignNameFieldLabel,
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    _error!,
                    style: AppText.of(
                      context,
                    ).caption.copyWith(color: AppColors.danger),
                  ),
                ],
                const SizedBox(height: AppSpace.s8),
                Text(
                  AppLocalizations.of(context).signingAgreesToTerms,
                  style: AppText.of(
                    context,
                  ).caption.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: AppSpace.s12),
                AppButton(
                  label: AppLocalizations.of(context).signContract,
                  onPressed: _confirm,
                ),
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
      setState(
        () => _error = AppLocalizations.of(context).writeNameAsOnContract,
      );
      return;
    }
    Navigator.of(context).pop(name);
  }
}
