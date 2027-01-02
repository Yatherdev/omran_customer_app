import 'dart:io';
import '../../../core/app_failure.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/account_repository.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_feedback.dart';
import 'account_scaffold.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../../l10n/app_localizations.dart';

part 'complaint_list.dart';
part 'complaint_widgets.dart';

/// الشكاوى: نوع الشكوى + الطلب المرتبط + الوصف + صور، والرد من فريق الخدمة.

class ComplaintScreen extends ConsumerStatefulWidget {
  const ComplaintScreen({super.key, this.initialKind, this.requestId});

  final String? initialKind;

  /// Complaint linked to an order - hides the manual order field and
  /// shows the TK- ticket number after submit.
  final String? requestId;

  /// القيم اللي بتتبعت للسيرفر بالعربي زي ما هي — العرض بس بيتترجم.
  static const kinds = [
    'الطلب متأخر',
    'المنتج فيه عيب',
    'المقاسات غلط',
    'مشكلة في الدفع',
    'مشكلة في التركيب',
    'صيانة',
    'حاجة تانية',
  ];

  static String kindLabel(AppLocalizations l10n, String kind) =>
      switch (kind) {
        'الطلب متأخر' => l10n.complaintKindLate,
        'المنتج فيه عيب' => l10n.complaintKindDefect,
        'المقاسات غلط' => l10n.complaintKindSize,
        'مشكلة في الدفع' => l10n.complaintKindPayment,
        'مشكلة في التركيب' => l10n.complaintKindInstall,
        'صيانة' => l10n.complaintKindMaintenance,
        'حاجة تانية' => l10n.complaintKindOther,
        _ => kind,
      };

  @override
  ConsumerState<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends ConsumerState<ComplaintScreen> {
  /// قايمة «شكاويك» بتتحدّث فورًا بعد أي إرسال أو رد.
  final GlobalKey<_MyComplaintsState> _complaintsKey =
      GlobalKey<_MyComplaintsState>();

  final _picker = ImagePicker();
  final _order = TextEditingController();
  final _desc = TextEditingController();
  String? _kind;
  final List<String> _photoPaths = [];
  final List<String> _photoPreviews = [];
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _kind =
        widget.initialKind != null &&
            ComplaintScreen.kinds.contains(widget.initialKind)
        ? widget.initialKind
        : null;
  }

  @override
  void dispose() {
    _order.dispose();
    _desc.dispose();
    super.dispose();
  }

  bool get _valid => _kind != null && _desc.text.trim().length >= 10;

  Future<void> _addPhoto() async {
    if (_photoPaths.length >= 3) return;
    try {
      final f = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (f == null) return;
      final bytes = await f.readAsBytes();
      final path = await ref
          .read(accountRepositoryProvider)
          .uploadComplaintPhoto(bytes);
      if (!mounted) return;
      setState(() {
        _photoPaths.add(path);
        _photoPreviews.add(f.path);
      });
    } catch (e) {
      logError('complaint_screen._addPhoto', e);
      if (mounted) {
        final failure = failureFrom(e, operation: 'complaint_photo');
        showOmranToast(
          context,
          AppLocalizations.of(context).complaintPhotoFailed(failure.message),
          tone: OmranDialogTone.danger,
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_valid || _sending) return;
    setState(() => _sending = true);
    try {
      final ticket = await ref
          .read(accountRepositoryProvider)
          .submitComplaint(
            kind: _kind!,
            orderNumber:
                widget.requestId == null && _order.text.trim().isNotEmpty
                ? _order.text.trim()
                : null,
            requestId: widget.requestId,
            description: _desc.text.trim(),
            photoPaths: _photoPaths,
          );
      if (!mounted) return;
      var ok = false;
      await showDialog<void>(
        context: context,
        barrierColor: AppColors.scrim,
        builder: (ctx) => OmranDialog(
          title: AppLocalizations.of(context).complaintSent,
          message: ticket == null
              ? AppLocalizations.of(context).complaintSentSoon
              : '${AppLocalizations.of(context).complaintTicket} $ticket - ${AppLocalizations.of(context).complaintStaffReply}',
          tone: OmranDialogTone.success,
          icon: Icons.check_rounded,
          primaryLabel: AppLocalizations.of(context).confirmOk,
          onPrimary: () {
            ok = true;
            Navigator.pop(ctx);
          },
        ),
      );
      if (!mounted) return;
      // الفورم بيتصفّر بعد الإرسال، والقايمة تحت بتتحدّث فورًا بالشكوى
      // الجديدة وحالتها.
      setState(() {
        _kind = null;
        _order.clear();
        _desc.clear();
        _photoPaths.clear();
        _photoPreviews.clear();
      });
      await _complaintsKey.currentState?.reload();
      if (ok == true && mounted) context.pop();
    } catch (e) {
      logError('complaint_screen._submit', e);
      if (mounted) {
        showOmranToast(
          context,
          failureFrom(e, operation: 'submit_complaint').message,
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AccountScaffold(
      title: l10n.complaintTitle,
      bottom: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.screenPadding),
          child: AppButton(
            label: l10n.sendComplaint,
            loading: _sending,
            onPressed: _valid ? _submit : null,
          ),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        children: [
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.problemType,
                  style: AppText.of(
                    context,
                  ).body.copyWith(color: AppColors.body),
                ),
                const SizedBox(height: AppSpace.x2),
                DropdownButtonFormField<String>(
                  initialValue: _kind,
                  decoration: InputDecoration(
                    hintText: l10n.chooseProblemType,
                  ),
                  items: [
                    for (final k in ComplaintScreen.kinds)
                      DropdownMenuItem(
                        value: k,
                        child: Text(ComplaintScreen.kindLabel(l10n, k)),
                      ),
                  ],
                  onChanged: (v) => setState(() => _kind = v),
                ),
                const SizedBox(height: AppSpace.x4),
                if (widget.requestId == null)
                  AppTextField(
                    controller: _order,
                    label: AppLocalizations.of(context).orderNumber,
                    hint: AppLocalizations.of(context).complaintOrderNumberHint,
                    suffix: const _OptionalChip(),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpace.x3),
                    decoration: BoxDecoration(
                      color: AppColors.oak100,
                      borderRadius: BorderRadius.circular(AppRadius.banner),
                    ),
                    child: Text(
                      AppLocalizations.of(context).complaintLinkedToOrder,
                      style: AppText.of(
                        context,
                      ).caption.copyWith(color: AppColors.muted),
                    ),
                  ),
                const SizedBox(height: AppSpace.x4),
                AppTextField(
                  controller: _desc,
                  label: AppLocalizations.of(context).complaintDescription,
                  hint: AppLocalizations.of(context).complaintDescriptionHint,
                  maxLines: 4,
                  onChanged: (_) => setState(() {}),
                ),
                if (_desc.text.trim().isNotEmpty &&
                    _desc.text.trim().length < 10)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.x1),
                    child: Text(
                      AppLocalizations.of(context).complaintDescriptionShort,
                      style: AppText.of(context).caption
                          .copyWith(color: AppColors.muted)
                          .copyWith(color: AppColors.clay700),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x4),
          _ComplaintPhotos(
            previews: _photoPreviews,
            canAdd: _photoPaths.length < 3,
            onAdd: _addPhoto,
            onRemove: (i) => setState(() {
              _photoPaths.removeAt(i);
              _photoPreviews.removeAt(i);
            }),
          ),
          const SizedBox(height: AppSpace.x6),
          _MyComplaints(key: _complaintsKey),
        ],
      ),
    );
  }
}
