// حالة إثبات التحويل والنسبة على العقد لازم يطلعوا بلغة الواجهة.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/formatters.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/payment/payment_record_tile.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('حالة الإثبات بلغتين', () {
    expect(proofStateLabel(ar, 'under_review'), 'بانتظار تأكيد الورشة');
    expect(proofStateLabel(ar, 'approved'), 'مقبول');
    expect(proofStateLabel(ar, 'rejected'), 'مرفوض');
    expect(proofStateLabel(en, 'under_review'), 'Waiting for the workshop to confirm');
    expect(proofStateLabel(en, 'approved'), 'Accepted');
    expect(proofStateLabel(en, 'rejected'), 'Rejected');
    expect(proofStateLabel(en, 'other'), '');
  });

  test('النسبة بلغتين', () {
    expect(AppFormats.of('ar').percent(40), contains('٪٤٠'));
    expect(AppFormats.of('en').percent(40), '40%');
    expect(AppFormats.of('en').percent(null), '');
  });
}
