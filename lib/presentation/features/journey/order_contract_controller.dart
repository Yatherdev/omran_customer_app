import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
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

  Future<String?> sign(
    String signatureName, {
    required AppLocalizations l10n,
    String? contractId,
  }) async {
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
      return _signError(l10n, e);
    } finally {
      state = const OrderContractState();
    }
  }

  /// سبب فشل التوقيع زي ما رجع من السيرفر — مش «حصلت مشكلة» اللي مش
  /// بتقول حاجة.
  static String _signError(AppLocalizations l10n, Object e) {
    final raw = e is PostgrestException ? e.message : e.toString();
    // السيرفر بيرمي «code: شرح» — بنقارن بالكود بس.
    final code = raw.split(':').first.trim();
    switch (code) {
      case 'multiple_contracts':
        return l10n.signErrMultipleContracts;
      case 'err_no_offer':
        return l10n.signErrNoOffer;
      case 'err_no_contract':
        return l10n.signErrNoContract;
      // العقد بيتوقّع بعد قبول العرض، والدفعات بتتولد من القبول مش من
      // التوقيع. الرسالة بتقول للعميل يعمل إيه.
      case 'err_quote_not_accepted':
        return l10n.signErrQuoteNotAccepted;
      case 'err_payments_missing':
        return l10n.signErrPaymentsMissing;
      case 'forbidden':
        return l10n.signErrForbidden;
    }
    if (e is SocketException || raw.contains('SocketException')) {
      return l10n.signErrOffline;
    }
    if (e is AuthException) return l10n.signErrSessionExpired;
    // النص الخام بيتسجل في اللوج (فوق) ومش بيوصل للعميل.
    return l10n.signErrGeneric;
  }
}

final orderContractFlowProvider = NotifierProvider.autoDispose
    .family<OrderContractController, OrderContractState, String>(
  OrderContractController.new,
);
