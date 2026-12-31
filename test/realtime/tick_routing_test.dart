// كل شاشة بتسمع نوع التغيير اللي بتعرضه، ومابتتفرجش على الباقي.
//
// الفشل هنا صامت: شاشة مربوطة بنوع غلط مابتقعش، بتقف عن التحديث وبس.
// عشان كده الاختبار بيمشي على كل provider، وبيجرّب النوع بتاعه (لازم يعيد
// القراءة) وكل نوع تاني (لازم مايعملش حاجة).
//
// طريقة الإثبات: كل repository متستبدل بواحد بيعدّ النداءات وبيرمي، فاللي
// بيتقاس هو «هل الشاشة رجعت تقرا؟» مش شكل البيانات.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/account_repository.dart';
import 'package:omran/data/chat_repository.dart';
import 'package:omran/data/models/chat.dart';
import 'package:omran/data/models/request.dart';
import 'package:omran/data/finance_repository.dart';
import 'package:omran/data/inspection_repository.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/payment_repository.dart';
import 'package:omran/data/quote_repository.dart';
import 'package:omran/data/realtime_db_tick.dart';
import 'package:omran/data/receipt_repository.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/data/warranty_repository.dart';
import 'package:omran/presentation/features/account/account_hub_screen.dart';
import 'package:omran/presentation/features/chat/chat_screen.dart';
import 'package:omran/presentation/features/chat/conversations_screen.dart';
import 'package:omran/presentation/features/expert_notes/expert_notes_screen.dart';
import 'package:omran/presentation/features/journey/production_data.dart';
import 'package:omran/presentation/features/notifications/notifications_data.dart';
import 'package:omran/presentation/features/requests/requests_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _client = SupabaseClient('https://example.supabase.co', 'anon');

int _n() => 0;

class _Receipt extends ReceiptRepository {
  _Receipt() : super(_client);
  int calls = 0;
  @override
  Future<PaymentReceipt> fetch(String paymentId) {
    calls++;
    throw StateError('fake');
  }
}

class _Inspection extends InspectionRepository {
  _Inspection() : super(_client);
  int calls = 0;
  @override
  Future<Map<String, dynamic>?> latest(String requestId) {
    calls++;
    throw StateError('fake');
  }
}

class _Finance extends FinanceRepository {
  _Finance() : super(_client);
  int calls = 0;
  @override
  Future<FinanceSnapshot> fetch() {
    calls++;
    throw StateError('fake');
  }
}

class _Warranty extends WarrantyRepository {
  _Warranty() : super(_client);
  int calls = 0;
  @override
  Future<List<SectionWarranty>> fetchMine() {
    calls++;
    throw StateError('fake');
  }
}

class _Payment extends PaymentRepository {
  _Payment() : super(_client);
  int payments = 0, proofs = 0, refunds = 0, due = 0, deposit = 0, one = 0;
  int number = 0, config = 0;

  @override
  Future<List<OrderPaymentRow>> fetchOrderPayments(String requestId) {
    payments++;
    return Future<List<OrderPaymentRow>>.value(const <OrderPaymentRow>[]);
  }

  @override
  Future<List<PaymentProofRow>> fetchPaymentProofs(List<String> paymentIds) {
    proofs++;
    throw StateError('fake');
  }

  @override
  Future<List<OrderRefundRow>> fetchRequestRefunds(String requestId) {
    refunds++;
    throw StateError('fake');
  }

  @override
  Future<Map<String, DuePayment>> fetchMyDuePayments() {
    due++;
    throw StateError('fake');
  }

  @override
  Future<OrderPayment?> fetchDepositPayment(String requestId) {
    deposit++;
    throw StateError('fake');
  }

  @override
  Future<OrderPayment?> fetchPayment(String paymentId) {
    one++;
    throw StateError('fake');
  }

  @override
  Future<String> fetchOrderNumber(String requestId) {
    number++;
    throw StateError('fake');
  }

  @override
  Future<Map<String, dynamic>> getPublicConfig() {
    config++;
    throw StateError('fake');
  }
}

class _Journey extends JourneyRepository {
  _Journey() : super(_client);
  int reviewCalls = 0, contractCalls = 0, journeyCalls = 0, stagesCalls = 0;

  @override
  Future<Map<String, dynamic>> review(String requestId) {
    reviewCalls++;
    throw StateError('fake');
  }

  @override
  Future<Map<String, dynamic>> contract(String requestId,
      {String? contractId}) {
    contractCalls++;
    throw StateError('fake');
  }

  @override
  Future<Map<String, dynamic>> journey(String requestId) {
    journeyCalls++;
    throw StateError('fake');
  }

  @override
  Future<Map<String, dynamic>> stages(String requestId) {
    stagesCalls++;
    throw StateError('fake');
  }
}

class _Requests extends RequestRepository {
  _Requests() : super(_client);
  int mine = 0;
  @override
  Future<List<Map<String, dynamic>>> fetchMyRequests() {
    mine++;
    throw StateError('fake');
  }
}

class _Chat extends ChatRepository {
  _Chat() : super(_client);
  int threads = 0, messages = 0, conversation = 0;

  @override
  Future<List<OrderThread>> fetchOrderThreads() {
    threads++;
    throw StateError('fake');
  }

  @override
  Future<List<ChatMessage>> fetchMessages(String conversationId,
      {int limit = 200, String? before}) {
    messages++;
    throw StateError('fake');
  }

  @override
  Future<Conversation?> fetchConversation(String conversationId) {
    conversation++;
    throw StateError('fake');
  }
}

class _Quote extends QuoteRepository {
  _Quote() : super(_client);
  int annotations = 0;
  @override
  Future<List<({RequestPhoto photo, List<PhotoAnnotation> notes})>>
      fetchAnnotatedPhotos(String requestId) {
    annotations++;
    throw StateError('fake');
  }
}

class _Account extends AccountRepository {
  _Account() : super(_client);
  int unread = 0, rows = 0;

  @override
  Future<int> countUnreadNotifications() {
    unread++;
    throw StateError('fake');
  }

  @override
  Future<List<Map<String, dynamic>>> fetchNotifications() {
    rows++;
    throw StateError('fake');
  }
}

void main() {
  late _Receipt receipt;
  late _Inspection inspection;
  late _Finance finance;
  late _Warranty warranty;
  late _Payment payment;
  late _Journey journey;
  late _Requests requests;
  late _Chat chat;
  late _Quote quote;
  late _Account account;
  late Map<DbTickKind, StreamController<int>> ticks;
  late ProviderContainer container;

  setUp(() {
    receipt = _Receipt();
    inspection = _Inspection();
    finance = _Finance();
    warranty = _Warranty();
    payment = _Payment();
    journey = _Journey();
    requests = _Requests();
    chat = _Chat();
    quote = _Quote();
    account = _Account();
    ticks = <DbTickKind, StreamController<int>>{
      for (final k in DbTickKind.values) k: StreamController<int>.broadcast(),
    };
    container = ProviderContainer(overrides: <Override>[
      receiptRepositoryProvider.overrideWithValue(receipt),
      inspectionRepositoryProvider.overrideWithValue(inspection),
      financeRepositoryProvider.overrideWithValue(finance),
      warrantyRepositoryProvider.overrideWithValue(warranty),
      paymentRepositoryProvider.overrideWithValue(payment),
      journeyRepositoryProvider.overrideWithValue(journey),
      requestRepositoryProvider.overrideWithValue(requests),
      chatRepositoryProvider.overrideWithValue(chat),
      quoteRepositoryProvider.overrideWithValue(quote),
      accountRepositoryProvider.overrideWithValue(account),
      for (final e in ticks.entries)
        realtimeTickProvider(e.key).overrideWith((ref) => e.value.stream),
    ]);
  });

  tearDown(() {
    container.dispose();
    for (final c in ticks.values) {
      c.close();
    }
  });

  /// بيقرا provider مرة، وبعدين بيبعت تغيير على كل نوع لوحده ويشوف مين
  /// اللي أعاد القراءة. [expected] هو النوع (أو الأنواع) اللي المفروض تعيد.
  Future<void> follows(String name, ProviderListenable listen,
      int Function() count, Set<DbTickKind> expected) async {
    final sub = container.listen<Object?>(listen, (_, __) {});
    await pumpEventQueue();
    for (final kind in DbTickKind.values) {
      final before = count();
      ticks[kind]!.add(1);
      await pumpEventQueue();
      final after = count();
      if (expected.contains(kind)) {
        expect(after, greaterThan(before),
            reason: '$name: لازم يعيد القراءة على $kind');
      } else {
        expect(after, before,
            reason: '$name: ماينفعش يعيد القراءة على $kind');
      }
    }
    sub.close();
  }

  const orders = <DbTickKind>{DbTickKind.orders};
  const money = <DbTickKind>{DbTickKind.money};
  const chatOnly = <DbTickKind>{DbTickKind.chat};
  const notifications = <DbTickKind>{DbTickKind.notifications};
  const config = <DbTickKind>{DbTickKind.config};
  const ordersMoney = <DbTickKind>{DbTickKind.orders, DbTickKind.money};
  const chatOrders = <DbTickKind>{DbTickKind.chat, DbTickKind.orders};

  test('خريطة الجداول: كل نوع عنده جداوله، والفلوس بتشمل جداول العرض', () {
    expect(kDbTickTables.keys.toSet(), DbTickKind.values.toSet());
    expect(kDbTickTables[DbTickKind.money], contains('order_payments'));
    expect(kDbTickTables[DbTickKind.money], contains('quotes'));
    expect(kDbTickTables[DbTickKind.money], contains('quote_versions'));
    expect(kDbTickTables[DbTickKind.orders], contains('requests'));
    expect(kDbTickTables[DbTickKind.chat], <String>['conversations', 'messages']);
    expect(kDbTickTables[DbTickKind.notifications], <String>['notifications']);
    expect(kDbTickTables[DbTickKind.config], <String>['app_config']);
    // مفيش جدول في نوعين غير جداول العرض: التكرار عمدي هناك بس.
    final moneyOnly = kDbTickTables[DbTickKind.money]!.toSet()
      ..removeAll(<String>['quotes', 'quote_versions', 'quote_items']);
    for (final k in DbTickKind.values) {
      if (k == DbTickKind.money) continue;
      expect(moneyOnly.intersection(kDbTickTables[k]!.toSet()), isEmpty,
          reason: 'الجدول مكرر بين money و$k');
    }
  });

  test('الفلوس', () async {
    await follows('receiptProvider', receiptProvider('p'), () => receipt.calls, money);
    await follows('financeProvider', financeProvider, () => finance.calls, money);
    await follows('orderPaymentsProvider', orderPaymentsProvider('r'), () => payment.payments, money);
    await follows('paymentProofsProvider', paymentProofsProvider('r'), () => payment.proofs, money);
    await follows('requestRefundsProvider', requestRefundsProvider('r'), () => payment.refunds, money);
    await follows('myDuePaymentsProvider', myDuePaymentsProvider, () => payment.due, money);
    await follows('depositPaymentProvider', depositPaymentProvider('r'), () => payment.deposit, money);
    await follows('orderPaymentProvider', orderPaymentProvider('p'), () => payment.one, money);
  });

  test('الطلبات', () async {
    await follows('requestInspectionProvider', requestInspectionProvider('r'), () => inspection.calls, orders);
    await follows('myWarrantiesProvider', myWarrantiesProvider, () => warranty.calls, orders);
    await follows('orderNumberProvider', orderNumberProvider('r'), () => payment.number, orders);
    await follows('orderReviewProvider', orderReviewProvider('r'), () => journey.reviewCalls, orders);
    await follows('myRequestsProvider', myRequestsProvider, () => requests.mine, orders);
    await follows('notesProvider', notesProvider('r'), () => quote.annotations, orders);
    await follows('hasActiveWarrantyProvider', hasActiveWarrantyProvider, () => warranty.calls, orders);
  });

  test('الطلبات + الفلوس (شاشات بتعرض الاتنين)', () async {
    await follows('orderContractProvider', orderContractProvider('r'), () => journey.contractCalls, ordersMoney);
    await follows('orderContractDocProvider', orderContractDocProvider(('r', null)), () => journey.contractCalls, ordersMoney);
    await follows('orderJourneyProvider', orderJourneyProvider('r'), () => journey.journeyCalls, ordersMoney);
    await follows('orderStagesProvider', orderStagesProvider('r'), () => journey.stagesCalls, ordersMoney);
  });

  test('الشات', () async {
    await follows('messagesProvider', messagesProvider('c'), () => chat.messages, chatOnly);
    await follows('conversationProvider', conversationProvider('c'), () => chat.conversation, chatOnly);
    await follows('orderThreadsProvider', orderThreadsProvider, () => chat.threads, chatOrders);
  });

  test('الإشعارات', () async {
    await follows('myNotificationsProvider', myNotificationsProvider, () => account.rows, notifications);
    await follows('unreadNotificationsProvider', unreadNotificationsProvider, () => account.unread, notifications);
  });

  test('الإعدادات', () async {
    await follows('publicConfigProvider', publicConfigProvider, () => payment.config, config);
  });
}
