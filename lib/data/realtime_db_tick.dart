import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// أنواع التغيير اللي الشاشات بتستنى عليها.
///
/// قبل كده كانت قناة واحدة بتسمع ١٩ جدول، وأي كتابة في أي جدول كانت بتعيد
/// قراءة كل حاجة: رسالة شات واحدة كانت بتعيد قراءة الطلبات والدفعات كمان.
/// دلوقتي كل نوع عنده قناته وجداوله، والشاشة بتسمع النوع اللي بتعرضه بس.
enum DbTickKind {
  /// رحلة الطلب: الطلب، العروض، العقد، المراحل، المراجعة، الضمانات،
  /// المعاينة، الصور.
  orders,

  /// الفلوس: الدفعات، الإثباتات، الإيصالات، الاستردادات.
  ///
  /// وفوقهم جداول العرض (quotes وquote_versions وquote_items): المبلغ اللي
  /// العميل عليه بيتغير بإصدار عرض جديد، وكل شاشات الفلوس بتعرض المبلغ ده.
  /// من غيرهم الشاشة كانت هتفضل شايفة الإجمالي القديم بعد إعادة التسعير.
  money,

  /// المحادثات والرسايل.
  chat,

  /// الإشعارات.
  notifications,

  /// إعدادات الورشة اللي بتتكتب من لوحة الموظفين.
  config,
}

/// الجداول اللي كل نوع بيسمعها. مصدر واحد للحقيقة: القناة بتتبني من هنا،
/// والاختبارات بتتأكد إن كل شاشة بتسمع النوع الصح.
const Map<DbTickKind, List<String>> kDbTickTables = <DbTickKind, List<String>>{
  DbTickKind.orders: <String>[
    'requests',
    'quotes',
    'quote_versions',
    'quote_items',
    'quote_materials',
    'order_contracts',
    'order_stages',
    'order_stage_photos',
    'production_stage_defs',
    'order_reviews',
    'order_review_notes',
    'order_review_note_replies',
    'order_change_requests',
    'order_warranties',
    'deliveries',
    'bookings',
    'complaints',
    'request_photos',
  ],
  DbTickKind.money: <String>[
    'order_payments',
    'payment_proofs',
    'payment_receipts',
    'order_refunds',
    // إعادة التسعير بتغيّر المبلغ، فشاشات الفلوس لازم تعيد القراءة.
    'quotes',
    'quote_versions',
    'quote_items',
  ],
  DbTickKind.chat: <String>['conversations', 'messages'],
  DbTickKind.notifications: <String>['notifications'],
  DbTickKind.config: <String>['app_config'],
};

/// عدّاد بيزيد مع كل تغيير في جداول النوع ده. أي provider بيسمعه بيتعاد.
///
/// قناة واحدة لكل نوع، واسمها فيه جزء متغيّر: إعادة بناء الـProviderScope
/// بتعمل اشتراك جديد قبل ما القديم يتشال في onDispose، والاسم الثابت كان
/// بيخلي الاتنين على نفس القناة.
/// autoDispose: القناة بتتقفل لما آخر شاشة بتسمع النوع ده تتقفل، بدل ما
/// تفضل مفتوحة على السوكيت طول عمر التطبيق.
final realtimeTickProvider = StreamProvider.autoDispose.family<int, DbTickKind>((
  ref,
  kind,
) {
  final client = Supabase.instance.client;
  final controller = StreamController<int>.broadcast();
  var tick = 0;
  Timer? debounce;

  void bump(PostgresChangePayload _) {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 400), () {
      if (!controller.isClosed) controller.add(++tick);
    });
  }

  var channel = client.channel(
    'omran-db-tick-${kind.name}-${DateTime.now().microsecondsSinceEpoch}',
  );
  for (final table in kDbTickTables[kind] ?? const <String>[]) {
    channel = channel.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: table,
      callback: bump,
    );
  }
  channel.subscribe();

  ref.onDispose(() {
    debounce?.cancel();
    controller.close();
    client.removeChannel(channel);
  });

  return controller.stream;
});
