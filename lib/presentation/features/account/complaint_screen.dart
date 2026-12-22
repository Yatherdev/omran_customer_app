import 'dart:io';
import '../../../core/app_failure.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/account_repository.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/feedback.dart';
import 'account_scaffold.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';

/// الشكاوى: نوع الشكوى + الطلب المرتبط + الوصف + صور، والرد من فريق الخدمة.

class ComplaintScreen extends ConsumerStatefulWidget {
  const ComplaintScreen({super.key, this.initialKind, this.requestId});

  final String? initialKind;

  /// Complaint linked to an order - hides the manual order field and
  /// shows the TK- ticket number after submit.
  final String? requestId;

  static const kinds = [
    'الطلب متأخر',
    'المنتج فيه عيب',
    'المقاسات غلط',
    'مشكلة في الدفع',
    'مشكلة في التركيب',
    'صيانة',
    'حاجة تانية',
  ];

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
        showOmranToast(context, 'حصلت مشكلة في رفع الصورة');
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
          title: 'تم إرسال شكوتك',
          message: ticket == null
              ? 'هنرجعلك في أقرب وقت.'
              : 'رقم بلاغك $ticket - هيرد عليك موظف خلال ساعات العمل.',
          tone: OmranDialogTone.success,
          icon: Icons.check_rounded,
          primaryLabel: 'تمام',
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
    return AccountScaffold(
      title: 'شكوى',
      bottom: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.screenPadding),
          child: AppButton(
            label: 'ابعت الشكوى',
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
                  'نوع المشكلة',
                  style: AppText.of(
                    context,
                  ).body.copyWith(color: AppColors.body),
                ),
                const SizedBox(height: AppSpace.x2),
                DropdownButtonFormField<String>(
                  initialValue: _kind,
                  decoration: const InputDecoration(
                    hintText: 'اختار نوع المشكلة',
                  ),
                  items: [
                    for (final k in ComplaintScreen.kinds)
                      DropdownMenuItem(value: k, child: Text(k)),
                  ],
                  onChanged: (v) => setState(() => _kind = v),
                ),
                const SizedBox(height: AppSpace.x4),
                if (widget.requestId == null)
                  AppTextField(
                    controller: _order,
                    label: 'رقم الطلب',
                    hint: 'اكتب رقم الطلب',
                    suffix: const _OptionalChip(),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpace.x3),
                    decoration: BoxDecoration(
                      color: AppColors.oak100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'البلاغ مرتبط بالطلب بتاعك',
                      style: AppText.of(
                        context,
                      ).caption.copyWith(color: AppColors.muted),
                    ),
                  ),
                const SizedBox(height: AppSpace.x4),
                AppTextField(
                  controller: _desc,
                  label: 'الوصف',
                  hint: 'اكتب اللي حصل بالتفصيل، وإحنا هنتواصل معاك.',
                  maxLines: 4,
                  onChanged: (_) => setState(() {}),
                ),
                if (_desc.text.trim().isNotEmpty &&
                    _desc.text.trim().length < 10)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.x1),
                    child: Text(
                      'اكتب ١٠ حروف على الأقل',
                      style: AppText.of(context).caption
                          .copyWith(color: AppColors.muted)
                          .copyWith(color: AppColors.clay700),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x4),
          Text(
            'صور (اختياري)',
            style: AppText.of(context).body.copyWith(color: AppColors.body),
          ),
          const SizedBox(height: AppSpace.x2),
          Wrap(
            spacing: AppSpace.x2,
            runSpacing: AppSpace.x2,
            children: [
              for (var i = 0; i < _photoPaths.length; i++)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      // معاينة محلية: الصورة على الجهاز مش على الشبكة.
                      child: Image.file(
                        File(_photoPreviews[i]),
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 72,
                          height: 72,
                          color: AppColors.oak200,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _photoPaths.removeAt(i);
                          _photoPreviews.removeAt(i);
                        }),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: AppColors.clay700,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(2),
                          child: const Icon(
                            Icons.close,
                            size: 14,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              if (_photoPaths.length < 3)
                InkWell(
                  onTap: _addPhoto,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppColors.oak400,
                        style: BorderStyle.solid,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.photo_camera_outlined,
                          color: AppColors.oak600,
                        ),
                        Text(
                          'أضف صورة',
                          style: AppText.of(
                            context,
                          ).caption.copyWith(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.x2),
          Text(
            'تقدر ترفع لحد ٣ صور',
            style: AppText.of(context).caption.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpace.x6),
          _MyComplaints(key: _complaintsKey),
        ],
      ),
    );
  }
}

/// My complaints list with status + confirm/reopen for resolved ones.
class _MyComplaints extends ConsumerStatefulWidget {
  const _MyComplaints({super.key});

  @override
  ConsumerState<_MyComplaints> createState() => _MyComplaintsState();
}

class _MyComplaintsState extends ConsumerState<_MyComplaints> {
  List<Map<String, dynamic>>? _rows;
  String? _error;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// بتتنادى من الشاشة بعد الإرسال — القايمة تتحدّث من غير ما تتقفل.
  Future<void> reload() => _load();

  Future<void> _load() async {
    try {
      final rows = await ref
          .read(accountRepositoryProvider)
          .fetchMyComplaints();
      if (mounted) {
        setState(() {
          _rows = rows;
          _error = null;
        });
      }
    } catch (e) {
      logError('complaint_screen._load', e);
      if (mounted) {
        setState(
          () => _error = failureFrom(e, operation: 'my_complaints').message,
        );
      }
    }
  }

  Future<void> _respond(String id, bool confirm) async {
    setState(() => _busyId = id);
    try {
      await ref.read(accountRepositoryProvider).respondToComplaint(id, confirm);
      await _load();
    } catch (e) {
      logError('complaint_screen._respond', e);
      if (mounted) {
        showOmranToast(context, 'حصلت مشكلة، جرّب تاني.');
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  static const _statusAr = {
    'open': 'مفتوحة',
    'in_progress': 'قيد المعالجة',
    'resolved': 'اتحلّت — مستنية تأكيدك',
    'closed': 'مقفولة',
  };

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    if (_error != null) {
      return AppErrorState(title: _error!, onRetry: _load);
    }
    if (rows == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'شكاويك',
          style: AppText.of(
            context,
          ).sectionTitle.copyWith(color: AppColors.heading),
        ),
        const SizedBox(height: AppSpace.x2),
        for (final c in rows)
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${c['ticket_no'] ?? ''} — ${c['kind'] ?? ''}',
                        style: AppText.of(
                          context,
                        ).body.copyWith(color: AppColors.body),
                      ),
                    ),
                    Text(
                      _statusAr[c['status'] as String?] ??
                          (c['status'] as String? ?? ''),
                      style: AppText.of(context).caption
                          .copyWith(color: AppColors.muted)
                          .copyWith(
                            color: c['status'] == 'resolved'
                                ? AppColors.warning
                                : AppColors.muted,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  c['description'] as String? ?? '',
                  style: AppText.of(
                    context,
                  ).caption.copyWith(color: AppColors.muted),
                  maxLines: 2,
                ),
                if ((c['staff_note'] as String?)?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 6),
                  Text(
                    'رد الفريق: ${c['staff_note']}',
                    style: AppText.of(context).caption
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.accent),
                  ),
                ],
                if (c['status'] == 'resolved') ...[
                  const SizedBox(height: AppSpace.x2),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'اتحلّت — أقفل البلاغ',
                          loading: _busyId == c['id'],
                          onPressed: () => _respond(c['id'] as String, true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButtonSecondary(
                          label: 'لسه فيه مشكلة',
                          onPressed: _busyId == c['id']
                              ? null
                              : () => _respond(c['id'] as String, false),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _OptionalChip extends StatelessWidget {
  const _OptionalChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.oak100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'اختياري',
        style: AppText.of(context).caption.copyWith(color: AppColors.muted),
      ),
    );
  }
}
