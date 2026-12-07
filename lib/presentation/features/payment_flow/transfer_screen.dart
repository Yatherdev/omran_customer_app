import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:ui' as ui;

import '../../widgets/overlays.dart';
import 'payment_flow_data.dart';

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
    final payment = ref.watch(depositPaymentProvider(requestId));
    final config = ref.watch(publicConfigProvider).valueOrNull;
    final pay = payment.valueOrNull;
    final amount = pay?.amountEgp ?? 0;
    final number =
        configValue(config, _isVodafone ? 'vodafone_number' : 'instapay_address');
    final whatsapp = configValue(config, 'whatsapp');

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
          PaymentCard(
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
                Text('المقدم ${configValue(config, 'deposit_percent').isEmpty ? 40 : configValue(config, 'deposit_percent')}%',
                    style: const TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 8.4,
                        color: Q.quiet)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PaymentCard(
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
          if (number.isEmpty) ...[
            const SizedBox(height: 12),
            const PaymentCard(
              child: Text(
                'تفاصيل التحويل مش متاحة حالياً. كلمنا وهنبعتلك الرقم على طول.',
                style: TextStyle(
                    fontFamily: Q.plex, fontSize: 12, color: Q.label),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            PaymentCard(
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

