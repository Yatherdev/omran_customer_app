import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_failure.dart';
import '../../../core/error_log.dart';
import '../../../data/journey_repository.dart';

/// حالة «المراجعة الفنية»: شغال واحد في المرة على مستوى الشاشة
/// (busy)، وحالة منفصلة لإرسال الردود من الفوتر (sending).
class OrderReviewState {
  const OrderReviewState({this.busy = false, this.sending = false});

  final bool busy;
  final bool sending;

  OrderReviewState copyWith({bool? busy, bool? sending}) =>
      OrderReviewState(
        busy: busy ?? this.busy,
        sending: sending ?? this.sending,
      );
}

/// كل أوامر المراجعة في مكان واحد: رد على طلب التعديل، طلب العرض،
/// إرسال الردود المحفوظة، وحفظ رد ملاحظة. الشاشة بتعرض وتبعت بس.
class OrderReviewController
    extends AutoDisposeFamilyNotifier<OrderReviewState, String> {
  @override
  OrderReviewState build(String requestId) =>
      const OrderReviewState();

  JourneyRepository get _repo => ref.read(journeyRepositoryProvider);

  void _refresh() => ref.invalidate(orderReviewProvider(arg));

  Future<AppFailure?> respondToChange(
    String changeId,
    bool accept, {
    String? note,
  }) async {
    state = state.copyWith(busy: true);
    try {
      await _repo.respondToChange(changeId, accept, note: note);
      _refresh();
      return null;
    } catch (e) {
      logError('order_review.respondToChange', e);
      return failureFrom(e, operation: 'respond_to_change');
    } finally {
      state = state.copyWith(busy: false);
    }
  }

  /// «اطلب عرض سعر»: بيرجّع رسالة الخطأ جاهزة للـtoast، أو null عند النجاح.
  Future<String?> requestQuote() async {
    state = state.copyWith(busy: true);
    try {
      await _repo.approveReview(arg);
      return null;
    } catch (e) {
      final text = e.toString();
      if (text.contains('change_pending')) {
        return const AppFailure(
          kind: AppFailureKind.conflict,
          message: 'فيه طلب تعديل لسه مستني ردك',
          messageEn: 'A change request is still waiting for your reply.',
          code: 'CHG',
        ).message;
      }
      return failureFrom(e, operation: 'request_quote').message;
    } finally {
      state = state.copyWith(busy: false);
    }
  }

  /// إرسال الردود المحفوظة على الملاحظات. [sent] = عدد الردود اللي اتبعتت.
  Future<({int sent, AppFailure? failure})> sendReplies() async {
    state = state.copyWith(sending: true);
    try {
      final sent = await _repo.sendReplies(arg);
      _refresh();
      return (sent: sent, failure: null);
    } catch (e) {
      logError('order_review.sendReplies', e);
      return (
        sent: 0,
        failure: failureFrom(e, operation: 'send_note_replies'),
      );
    } finally {
      state = state.copyWith(sending: false);
    }
  }

  Future<AppFailure?> saveNoteReply(String noteId, String body) async {
    try {
      await _repo.saveNoteReply(noteId, body);
      _refresh();
      return null;
    } catch (e) {
      logError('order_review.saveNoteReply', e);
      return failureFrom(e, operation: 'save_note_reply');
    }
  }
}

final orderReviewFlowProvider = NotifierProvider.autoDispose
    .family<OrderReviewController, OrderReviewState, String>(
  OrderReviewController.new,
);
