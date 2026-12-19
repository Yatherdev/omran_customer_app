// حالة الاتصال زي ما التطبيق شافها من طلباته هو.
//
// مفيش مكتبة اتصال: أي طلب بيفشل بسبب الشبكة بيسجّل «مفيش اتصال»، وأول طلب
// بيرجع رد (نجح، أو فشل بسبب السيرفر مش الشبكة) بيشيل العلامة. الهيدر بيرسم
// شريط صغير وهو شايف العلامة، فالشريط بيختفي لوحده أول ما الشبكة ترجع.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// علامة واحدة على مستوى التطبيق: «آخر طلب فشل بسبب الشبكة».
class OfflineStatus extends ChangeNotifier {
  OfflineStatus._();

  static final OfflineStatus instance = OfflineStatus._();

  bool _offline = false;

  bool get offline => _offline;

  void markOffline() {
    if (_offline) return;
    _offline = true;
    notifyListeners();
  }

  void markOnline() {
    if (!_offline) return;
    _offline = false;
    notifyListeners();
  }

  /// للاختبارات: بترجّع العلامة لأولها.
  @visibleForTesting
  void reset() {
    _offline = false;
  }
}

/// عميل HTTP بيسجّل نتيجة كل طلب في [OfflineStatus].
///
/// بيتحط على عميل سوبابيز في `main`، فكل طلب في التطبيق بيمشي من هنا:
/// الفشل بسبب الشبكة بيولّع العلامة، وأي رد بيرجّعها.
class OfflineAwareClient extends http.BaseClient {
  OfflineAwareClient([http.Client? inner]) : _inner = inner ?? http.Client();

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    try {
      final response = await _inner.send(request);
      OfflineStatus.instance.markOnline();
      return response;
    } on SocketException {
      OfflineStatus.instance.markOffline();
      rethrow;
    } on http.ClientException {
      OfflineStatus.instance.markOffline();
      rethrow;
    } on TimeoutException {
      OfflineStatus.instance.markOffline();
      rethrow;
    }
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}
