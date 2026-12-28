// ورقة الطلب PDF: بتتبني من البيانات الحقيقية، صفحة A4، ومن غير أي رقم فلوس.
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/order_pdf.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/data/share_sheet.dart';

ShareSheet _sheet({List<SharePhoto> photos = const <SharePhoto>[]}) => ShareSheet(
      orderNumber: 'OM-001158',
      section: 'المطبخ',
      rooms: <ShareRoom>[
        ShareRoom(
          name: 'المطبخ',
          notes: 'الحوض على الناحية الشمال',
          placeReady: 'جاهز للقياس',
          fields: const <ShareField>[
            ShareField(label: 'الحوائط', valueCm: 300, source: 'estimated'),
            ShareField(label: 'ارتفاع السقف', valueCm: 270, source: 'estimated'),
          ],
          photos: photos,
        ),
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppLocalizations ar;
  late AppLocalizations en;
  setUpAll(() async {
    ar = await AppLocalizations.delegate.load(const Locale('ar'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  test('الورقة بتطلع PDF سليم من غير صور', () async {
    final bytes = await buildOrderPdf(
      sheet: _sheet(),
      images: const <String, Uint8List>{},
      l10n: ar,
      materials: 'متوازن',
      date: DateTime(2026, 12, 20),
    );
    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('بالإنجليزي: الورقة بتطلع PDF سليم بالعناوين الإنجليزية', () async {
    final bytes = await buildOrderPdf(
      sheet: _sheet(),
      images: const <String, Uint8List>{},
      l10n: en,
      materials: 'Balanced',
      date: DateTime(2026, 12, 20),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });

  test('الورقة بتقبل صور من غير ما تقع', () async {
    final bytes = await buildOrderPdf(
      sheet: _sheet(photos: const <SharePhoto>[
        SharePhoto(storagePath: 'a.jpg'),
        SharePhoto(storagePath: 'b.jpg'),
      ]),
      images: const <String, Uint8List>{},
      l10n: ar,
      date: DateTime(2026, 12, 20),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
