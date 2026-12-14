// SCREEN 9 — شارك طلبك
// One A4 page, generated on device. No name, no phone, no address, no price.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_flow_scaffold.dart';
import 'order_steps.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_paper_mock.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_skeleton.dart';

class ShareScreen extends ConsumerStatefulWidget {
  const ShareScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends ConsumerState<ShareScreen> {
  Map<String, dynamic>? _request;
  bool _loading = true;
  bool _generating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final request = await ref.read(requestRepositoryProvider).fetchRequest(widget.requestId);
      if (!mounted) return;
      setState(() {
        _request = request;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل طلبك، جرّب تاني';
        });
      }
    }
  }

  String get _section {
    final c = _request?['categories'] as Map<String, dynamic>?;
    return (c?['name_ar'] as String?) ?? '';
  }

  Map<String, dynamic> get _fields =>
      (_request?['fields'] as Map<String, dynamic>?) ?? const {};

  String get _level => switch (_request?['level']) {
        'economy' => 'اقتصادي',
        'balanced' => 'متوازن',
        'premium' => 'فاخر',
        'recommend' => 'رشّح لي الأنسب',
        _ => '—',
      };

  String get _orderNumber {
    final raw = widget.requestId.replaceAll('-', '');
    return raw.length >= 6 ? raw.substring(0, 6).toUpperCase() : raw.toUpperCase();
  }

  Future<File> _buildPdf() async {
    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSansArabic-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSansArabic-Bold.ttf'));
    final doc = pw.Document();
    final rows = <List<String>>[
      ['القسم', _section],
      for (final e in _fields.entries)
        [
          (e.value as Map<String, dynamic>)['label'] as String? ?? e.key,
          '${(e.value as Map)['value_cm'] ?? '—'} سم · ${_sourceLabel((e.value as Map)['source'] as String?)}',
        ],
      ['الخامات', _level],
      ['ملاحظاتك', '${((_request?['needs'] as List?) ?? const []).length} اختيار'],
    ];
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('عمران · طلب تصميم', style: pw.TextStyle(font: bold, fontSize: 18)),
            pw.SizedBox(height: 4),
            pw.Text('طلب رقم $_orderNumber', style: pw.TextStyle(font: font, fontSize: 11)),
            pw.Divider(),
            pw.SizedBox(height: 8),
            for (final r in rows)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 4),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(r[0], style: pw.TextStyle(font: font, fontSize: 11)),
                    pw.Text(r[1], style: pw.TextStyle(font: bold, fontSize: 11)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/omran-$_orderNumber.pdf');
    await file.writeAsBytes(await doc.save());
    return file;
  }

  String _sourceLabel(String? source) => switch (source) {
        'measured' => 'مقيس',
        'estimated' => 'تقديري',
        _ => 'مش معروف',
      };

  Future<void> _download() async {
    setState(() => _generating = true);
    try {
      final file = await _buildPdf();
      await Share.shareXFiles([XFile(file.path)], text: 'طلب رقم $_orderNumber');
    } catch (_) {
      if (mounted) setState(() => _error = 'مش قادرين نجهّز الورقة، جرّب تاني');
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppFlowScaffold(
      title: 'شارك طلبك',
      steps: OrderSteps.single, step: 4,
      onBack: () => context.pop(),
      busy: _generating,
      banner: _error == null
          ? null
          : AppBanner(
              message: _error!,
              tone: AppBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: 'جرّب تاني',
              onAction: () {
                setState(() => _error = null);
                _download();
              },
            ),
      body: _loading
          ? const AppSkeletonList(rows: 3)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppHero(
                  title: 'شارك طلبك',
                  message: 'الصفحة دي بتجمع طلبك في ورقة واحدة. تقدر تنزّلها PDF، أو تبعتها على واتساب.',
                ),
                const SizedBox(height: AppSpace.x4),
                const AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الصفحة دي بتعمل إيه', style: AppType.bodyStrong),
                      SizedBox(height: AppSpace.x1),
                      Text(
                        'بتاخد اللي كتبته واختارته — القسم، المقاسات، الخامات، والملاحظات — وتحوّله لورقة واحدة تقدر تحتفظ بيها أو تبعتها.',
                        style: AppType.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.blockGap),
                AppCard(
                  onTap: _generating ? null : _download,
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('تنزيل PDF', style: AppType.bodyStrong),
                      SizedBox(height: AppSpace.x1),
                      Text('ورقة واحدة على جهازك', style: AppType.caption),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.blockGap),
                AppCard(
                  onTap: _generating ? null : _download,
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('إرسال على واتساب', style: AppType.bodyStrong),
                      SizedBox(height: AppSpace.x1),
                      Text('بيفتح المحادثة والورقة جاهزة', style: AppType.caption),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.x4),
                const AppSectionLabel('شكل الورقة'),
                const SizedBox(height: AppSpace.x2),
                AppPaperMock(
                  orderNumber: 'طلب رقم $_orderNumber',
                  sectionName: _section,
                  fieldsSummary: _fields.isEmpty
                      ? '—'
                      : '${_fields.length} مقاس مسجل',
                  levelLabel: _level,
                  notesCount: ((_request?['needs'] as List?) ?? const []).length,
                ),
                const SizedBox(height: AppSpace.x4),
                const AppBanner(
                  message: 'مفيش أسماء على الورقة. فيها الطلب نفسه ورقمه، وبس.',
                  tone: AppBannerTone.info,
                  iconPaths: OmranIcons.lock,
                ),
              ],
            ),
      primary: AppButton(
        label: 'إرسال الطلب إلى عمران',
        onPressed: _loading || _generating
            ? null
            : () async {
                await ref.read(requestRepositoryProvider).submit(widget.requestId);
                if (context.mounted) context.push('/request/${widget.requestId}/sent');
              },
      ),
      secondary: AppButtonSecondary(label: 'رجوع للمراجعة', onPressed: () => context.pop()),
    );
  }
}
