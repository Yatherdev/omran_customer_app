import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/error_log.dart';
import '../../../data/journey_repository.dart';

/// حالة توقيع العقد: شغل واحد في المرة.
class OrderContractState {
  const OrderContractState({this.busy = false});

  final bool busy;
}

/// توقيع العقد للعميل. بيرجّع رسالة الخطأ جاهزة للـtoast أو null عند النجاح.
class OrderContractController
    extends AutoDisposeFamilyNotifier<OrderContractState, String> {
  @override
  OrderContractState build(String requestId) =>
      const OrderContractState();

  Future<String?> sign(String signatureName, {String? contractId}) async {
    state = const OrderContractState(busy: true);
    try {
      await ref.read(journeyRepositoryProvider).signContract(
            arg,
            signatureName,
            'android-app',
            contractId: contractId,
          );
      ref.invalidate(orderContractProvider(arg));
      ref.invalidate(orderContractDocProvider((arg, contractId)));
      return null;
    } catch (e) {
      logError('order_contract.sign', e);
      return _signError(e);
    } finally {
      state = const OrderContractState();
    }
  }

  /// سبب فشل التوقيع زي ما رجع من السيرفر — مش «حصلت مشكلة» اللي مش
  /// بتقول حاجة.
  static String _signError(Object e) {
    final raw = e is PostgrestException ? e.message : e.toString();
    // السيرفر بيرمي «code: شرح» — بنقارن بالكود بس.
    final code = raw.split(':').first.trim();
    switch (code) {
      case 'multiple_contracts':
        return 'الطلب فيه أكتر من عقد — اختار الوحدة اللي عايز توقّع عقدها الأول.';
      case 'err_no_offer':
        return 'مفيش عرض سعر معتمد للطلب، فمش قادرين نجهّز العقد.';
      case 'err_no_contract':
        return 'العقد لسه ما اتصدرش للطلب ده.';
      // العقد بيتوقّع بعد قبول العرض، والدفعات بتتولد من القبول مش من
      // التوقيع. الرسالة بتقول للعميل يعمل إيه.
      case 'err_quote_not_accepted':
        return 'لازم تقبل عرض السعر الأول، والعقد بيتوقّع بعدها. ارجع لخطوة العرض واقبله.';
      case 'err_payments_missing':
        return 'الطلب ده محتاج تصليح من الفريق قبل التوقيع. كلّمنا من محادثة الطلب.';
      case 'forbidden':
        return 'مش مسموح بتوقيع العقد من الحساب ده.';
    }
    if (e is SocketException || raw.contains('SocketException')) {
      return 'مش قادرين نوصل للسيرفر. اتأكد من النت وجرّب تاني.';
    }
    if (e is AuthException) return 'الجلسة انتهت. سجّل دخول تاني.';
    // النص الخام بيتسجل في اللوج (فوق) ومش بيوصل للعميل.
    return 'مش قادرين نوقّع العقد دلوقتي. جرّب تاني، ولو فضلت المشكلة كلّمنا.';
  }
}

final orderContractFlowProvider = NotifierProvider.autoDispose
    .family<OrderContractController, OrderContractState, String>(
  OrderContractController.new,
);
