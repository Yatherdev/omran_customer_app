import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:ui' as ui;

import 'payment_flow_data.dart';

// ---------------------------------------------------------------------------
// S8 — visit confirmed
// ---------------------------------------------------------------------------

class VisitConfirmedScreen extends ConsumerWidget {
  const VisitConfirmedScreen({
    super.key,
    required this.requestId,
    required this.code,
    required this.startIso,
    required this.endIso,
  });

  final String requestId;
  final String code;
  final String startIso;
  final String endIso;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final start = DateTime.tryParse(startIso)?.toLocal();
    final end = DateTime.tryParse(endIso)?.toLocal();
    final config = ref.watch(publicConfigProvider).valueOrNull;
    final address = configValue(config, 'workshop_address');
    final whatsapp = configValue(config, 'whatsapp');

    Widget row(String label, String value, {bool ltr = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Text(label,
                style: const TextStyle(
                    fontFamily: Q.plex, fontSize: 8.4, color: Q.label)),
            const Spacer(),
            Directionality(
              textDirection:
                  ltr ? ui.TextDirection.ltr : ui.TextDirection.rtl,
              child: Text(value,
                  style: const TextStyle(
                      fontFamily: Q.amiri,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Q.ink)),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Q.page,
      appBar: AppBar(
        backgroundColor: Q.sheet,
        automaticallyImplyLeading: false,
        title: const Text('تم تأكيد الزيارة'),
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
                border: Border.all(color: Q.ok),
              ),
              child: const Icon(Icons.check, size: 28, color: Q.ok),
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text('تم تأكيد الزيارة',
                style: TextStyle(
                    fontFamily: Q.amiri,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Q.ink)),
          ),
          const SizedBox(height: 24),
          PaymentCard(
            child: Column(
              children: [
                if (start != null)
                  row('اليوم', DateFormat('EEEE d MMMM y', 'ar').format(start)),
                if (start != null && end != null)
                  row('الساعة',
                      '${DateFormat('h:mm a', 'en').format(start)} - ${DateFormat('h:mm a', 'en').format(end)}',
                      ltr: true),
                if (address.isNotEmpty) row('العنوان', address),
                row('رقم الحجز', code, ltr: true),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.event, size: 18),
              label: const Text('أضف للتقويم',
                  style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Q.btnText)),
              style: FilledButton.styleFrom(
                backgroundColor: Q.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: () => context.pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: Q.primary,
                side: const BorderSide(color: Q.btnLine),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('رجوع للطلب',
                  style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 14,
                      color: Q.primary)),
            ),
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              style: const TextStyle(
                  fontFamily: Q.plex, fontSize: 8.8, color: Q.quiet),
              children: [
                const TextSpan(text: 'لو محتاج تغيّر الميعاد، كلّمنا على '),
                TextSpan(
                  text: 'واتساب',
                  style: const TextStyle(
                      color: Q.primary, fontWeight: FontWeight.w700),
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

