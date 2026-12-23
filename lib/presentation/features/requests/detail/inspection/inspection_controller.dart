import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/app_failure.dart';
import '../../../../../data/inspection_repository.dart';

/// حالة تدفق المعاينة: شغل واحد في المرة. أي أمر بيرجّع [AppFailure]
/// لما يفشل وnull لما ينجح — الشاشة بتعرض النتيجة بس.
class InspectionFlowState {
  const InspectionFlowState({this.busy = false});

  final bool busy;
}

class InspectionFlowController
    extends AutoDisposeFamilyNotifier<InspectionFlowState, String> {
  @override
  InspectionFlowState build(String requestId) =>
      const InspectionFlowState();

  InspectionRepository get _repo =>
      ref.read(inspectionRepositoryProvider);

  void _setBusy(bool value) =>
      state = InspectionFlowState(busy: value);

  void _refresh() =>
      ref.invalidate(requestInspectionProvider(arg));

  /// حجز جديد أو تغيير ميعاد أو إلغاء-ثم-حجز — كله مسار واحد في السيرفر.
  /// بيرجّع الخطأ لو فشل وnull لو نجح.
  Future<AppFailure?> submitBooking({
    required DateTime date,
    required String address,
    String? note,
    TimeOfDay? time,
    String? rescheduleId,
    String? cancelFirstId,
  }) async {
    _setBusy(true);
    try {
      if (rescheduleId != null) {
        await _repo.reschedule(rescheduleId, date, time: time);
      } else {
        if (cancelFirstId != null) await _repo.cancel(cancelFirstId);
        await _repo.request(arg, date, address, note, time: time);
      }
      _refresh();
      return null;
    } catch (e) {
      return failureFrom(e, operation: 'request_inspection');
    } finally {
      _setBusy(false);
    }
  }

  /// قرار العميل على ميعاد اقترحته الشركة. الإلغاء-المحلي مش هنا —
  /// الشاشة بتقرر تفتح ورقة الاختيار بعد الرفض.
  Future<AppFailure?> answerProposal(
    String bookingId, {
    required bool accept,
  }) async {
    _setBusy(true);
    try {
      await _repo.answerProposal(bookingId, accept: accept);
      _refresh();
      return null;
    } catch (e) {
      return failureFrom(e, operation: 'answer_inspection_proposal');
    } finally {
      _setBusy(false);
    }
  }

  Future<AppFailure?> cancel(String bookingId) async {
    _setBusy(true);
    try {
      await _repo.cancel(bookingId);
      _refresh();
      return null;
    } catch (e) {
      return failureFrom(e, operation: 'cancel_inspection');
    } finally {
      _setBusy(false);
    }
  }

  /// حفظ المقاسات. بيرجّع true/false بس — رسالة الفشل ثابتة في الشاشة.
  Future<bool> saveMeasurements(
    List<Map<String, dynamic>> values, {
    String? note,
  }) async {
    _setBusy(true);
    try {
      await _repo.saveMeasurements(arg, values, note: note);
      _refresh();
      return true;
    } catch (_) {
      return false;
    } finally {
      _setBusy(false);
    }
  }
}

final inspectionFlowProvider = NotifierProvider.autoDispose
    .family<InspectionFlowController, InspectionFlowState, String>(
  InspectionFlowController.new,
);
