// استلمنا طلبك (الإيصال)
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/config_numbers.dart';
import '../../../core/formatters.dart';
import '../../../data/ops_config.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/request_repository.dart';
import 'order_share.dart';
import '../../../widgets/app_icons.dart';
import '../../../widgets/app_button.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';

part 'sent_ticket.dart';

class SentScreen extends ConsumerStatefulWidget {
  const SentScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<SentScreen> createState() => _SentScreenState();
}

class _SentScreenState extends ConsumerState<SentScreen> {
  Map<String, dynamic>? _request;
  bool _loading = true;
  bool _sharing = false;
  String? _error;

  /// فشل القراءة بيتحوّل للغة وقت الرسم (مفيش context في initState).
  bool _loadFailed = false;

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
          _loadFailed = true;
        });
      }
    }
  }

  /// ورقة الطلب PDF: بتتبني على الجهاز وبتتفتح في شيت المشاركة بتاع
  /// الموبايل نفسه.
  Future<void> _sharePdf() async {
    final l10n = AppLocalizations.of(context);
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      await shareOrderPdf(
        repo: ref.read(requestRepositoryProvider),
        catalog: ref.read(catalogRepositoryProvider),
        requestId: widget.requestId,
        l10n: l10n,
      );
    } catch (e) {
      logError('sent_screen._sharePdf', e);
      if (mounted) showOmranToast(context, l10n.weCouldnTPrepare);
    } finally {
      if (mounted) setState(() => _sharing = false);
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
    final formats = AppFormats.of(AppLocalizations.of(context).localeName);
    final text = DateFormat('d MMMM y', formats.isArabic ? 'ar' : 'en')
        .format(parsed);
    return formats.isArabic ? toArabicDigits(text) : text;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        context.go('/home');
      },
      child: Scaffold(
        backgroundColor: AppColors.surfaceCanvasDeep,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: _loading
                      ? const AppSkeletonList(rows: 3)
                      : (_error != null || _loadFailed)
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpace.s24),
                            child: OmranBanner(
                              message: _error ?? l10n.weCouldnTLoad4,
                              tone: OmranBannerTone.danger,
                              iconPaths: OmranIcons.alert,
                            ),
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSize.receiptPadH,
                              ),
                              child: const _Header(),
                            ),
                            const SizedBox(height: AppSize.receiptHeadGap),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSize.receiptPadH,
                              ),
                              child: Center(
                              child: _SentTicket(
                                orderNumber: _orderNumber,
                                section: _section,
                                createdAt: _createdAt,
                                sharing: _sharing,
                                requestId: widget.requestId,
                                onSharePdf: _sharePdf,
                              ),
                            ),
                            ),
                          ],
                        ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

}
