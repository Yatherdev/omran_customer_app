import '../../../core/formatters.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:ui' as ui;

import '../../../core/workshop_info.dart';
import 'payment_data.dart';
import '../../../core/theme/theme.dart';

class VisitConfirmedScreen extends ConsumerWidget {
  const VisitConfirmedScreen({
    super.key,
    required this.requestId,
    required this.bookingId,
    required this.dateIso,
    required this.timeHHmm,
  });

  final String requestId;
  final String bookingId;
  final String dateIso;
  final String timeHHmm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final start = dateIso.isEmpty ? null : DateTime.tryParse(dateIso);
    final timeLabel = timeHHmm.isEmpty
        ? null
        : '${timeHHmm.substring(0, 2)}:${timeHHmm.substring(3)}';
    final config = ref.watch(publicConfigProvider).valueOrNull;
    final address = configValueOr(
      config,
      'workshop_address',
      WorkshopInfo.address,
    );
    final whatsapp = configValueOr(
      config,
      'whatsapp',
      WorkshopInfo.whatsappDial,
    );

    Widget row(String label, String value, {bool ltr = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'IBMPlexSansArabic',
                fontSize: context.sizes.f(12),
                color: AppColors.quietText,
              ),
            ),
            const Spacer(),
            Directionality(
              textDirection: ltr ? ui.TextDirection.ltr : ui.TextDirection.rtl,
              child: Text(
                value,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: context.sizes.f(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.heading,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        automaticallyImplyLeading: false,
        title: const Text('تم إرسال طلب الموعد'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 24),
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.deepSuccess),
              ),
              child: const Icon(
                Icons.check,
                size: 28,
                color: AppColors.deepSuccess,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              'تم تأكيد الزيارة',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: context.sizes.f(22),
                fontWeight: FontWeight.w700,
                color: AppColors.heading,
              ),
            ),
          ),
          const SizedBox(height: 24),
          PaymentCard(
            child: Column(
              children: [
                if (start != null)
                  row(
                    'اليوم',
                    toArabicDigits(
                      DateFormat('EEEE d MMMM y', 'ar').format(start),
                    ),
                  ),
                if (timeLabel != null) row('الساعة', timeLabel, ltr: true),
                if (address.isNotEmpty) row('العنوان', address),
                const SizedBox(height: 8),
                Text(
                  'طلبك وصل للورشة وهيأكّد معاك الموعد. هتلاقي التأكيد هنا.',
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(12),
                    color: AppColors.quietText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: () => context.pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.quietLine),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'رجوع للطلب',
                style: TextStyle(
                  fontFamily: 'IBMPlexSansArabic',
                  fontSize: context.sizes.f(14),
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              style: TextStyle(
                fontFamily: 'IBMPlexSansArabic',
                fontSize: context.sizes.f(12),
                color: AppColors.quieterText,
              ),
              children: [
                const TextSpan(text: 'لو محتاج تغيّر الميعاد، كلّمنا على '),
                TextSpan(
                  text: 'واتساب',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                  recognizer: whatsapp.isEmpty
                      ? null
                      : (TapGestureRecognizer()
                          ..onTap = () => launchUrl(
                            Uri.parse('https://wa.me/$whatsapp'),
                            mode: LaunchMode.externalApplication,
                          )),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
