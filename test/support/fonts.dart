// تحميل خطوط التطبيق في التستات، ومعاها خط أيقونات Material لو موجود في SDK.
//
// مسار الخط بيتجاب من FLUTTER_ROOT اللي بيحدده أداة flutter، عشان يشتغل
// على أي جهاز (CI كمان) من غير مسار ثابت.
import 'dart:io';

import 'package:flutter/services.dart';

Future<void> loadAppFonts() async {
  for (final s in <List<String>>[
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Medium.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Bold.ttf'],
    ['Amiri', 'assets/fonts/Amiri-Bold.ttf'],
  ]) {
    final l = FontLoader(s[0]);
    l.addFont(Future.value(ByteData.view(File(s[1]).readAsBytesSync().buffer)));
    await l.load();
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null || root.isEmpty) return;
  final icons = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (!icons.existsSync()) return;
  final l = FontLoader('MaterialIcons');
  l.addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
  await l.load();
}
