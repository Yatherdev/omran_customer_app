// استلمنا طلبك (الإيصال)
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:intl/intl.dart';

import '../../../core/config_numbers.dart';
import '../../../core/formatters.dart';
import '../../../data/ops_config.dart';
import '../../../data/request_repository.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import 'sent_view.dart';

class SentScreen extends ConsumerStatefulWidget {
  const SentScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<SentScreen> createState() => _SentScreenState();
}

class _SentScreenState extends ConsumerState<SentScreen> {
  Map<String, dynamic>? _request;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final request = await ref
          .read(requestRepositoryProvider)
          .fetchRequest(widget.requestId);
      if (!mounted) return;
      setState(() {
        _request = request;
        _loading = false;
      });
    } catch (e) {
      logError('sent_screen._load', e);
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل رقم طلبك، جرّب تاني.';
        });
      }
    }
  }

  /// رقم الطلب الرسمي (OM-XXXXXX) — نفس المرجع على كل شاشات العميل.
  /// مفيش رقم مخترع من الـuuid: الطلب بقى بياخد رقمه من الداتا بيز وقت
  /// الإنشاء، ولو لسه ما وصلش بنقول للعميل إنه هيوصله في رسالة.
  String? get _orderNumber {
    final orderNumber = (_request?['order_number'] as String?)?.trim();
    return (orderNumber == null || orderNumber.isEmpty) ? null : orderNumber;
  }

  String get _section {
    final raw = _request?['categories'];
    final c = raw is Map ? Map<String, dynamic>.from(raw) : null;
    return (c?['name_ar'] as String?) ?? '';
  }

  String get _createdAt {
    final raw = _request?['submitted_at'] as String?;
    final parsed = raw == null ? null : DateTime.tryParse(raw);
    if (parsed == null) return '';
    return toArabicDigits(DateFormat('d MMMM y', 'ar').format(parsed));
  }

  @override
  Widget build(BuildContext context) {
    final ops = ref.watch(opsConfigProvider).valueOrNull ?? OpsConfig.empty;
    final hours = ops.expectedResponseHours;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        context.go('/home');
      },
      child: Scaffold(
        backgroundColor: AppColors.surfaceCanvasDeep,
        body: SafeArea(
          child: _loading
              ? const AppSkeletonList(rows: 3)
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: OmranBanner(
                          message: _error!,
                          tone: OmranBannerTone.danger,
                          iconPaths: OmranIcons.alert,
                        ),
                      ),
                    )
                  : SentView(
                      title: 'استلمنا طلبك',
                      orderLine: 'هنراجع التصميم والمقاسات والخامات، ونتواصل '
                          'معاك لو محتاجين أي تفاصيل قبل عرض السعر.',
                      orderNumber: _orderNumber ?? 'رقمك هيوصلك في رسالة',
                      orderType: _section.isEmpty ? null : _section,
                      submittedAt: _createdAt.isEmpty ? null : _createdAt,
                      steps: const [
                        OmranSentStep(title: 'مراجعة فنية للتصميم والمقاسات'),
                        OmranSentStep(
                          title: 'عرض السعر',
                          note: 'بعد المراجعة، ومكتوب فيه تاريخ انتهاء صلاحيته',
                        ),
                      ],
                      reviewEta: hours == null
                          ? null
                          : 'خلال ${workHoursPhrase(hours)}',
                      onTrack: () =>
                          context.push('/request/${widget.requestId}'),
                      onShare: () =>
                          context.push('/request/${widget.requestId}/share'),
                    ),
        ),
      ),
    );
  }
}
