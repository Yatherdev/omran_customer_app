import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/chat_repository.dart';
import 'package:omran/presentation/features/chat/chat_widgets.dart';
import 'package:omran/presentation/theme/colors.dart';

void main() {
  group('OrderThread', () {
    test('محادثة موجودة ومستنية رد العميل', () {
      const t = OrderThread(
        requestId: 'r1',
        orderNumber: 'WD-1042',
        title: 'دواليب غرفة نوم',
        requestStatus: 'in_production',
        conversationId: 'c1',
        conversationStatus: 'waiting_customer',
      );
      expect(t.hasConversation, isTrue);
      expect(t.waitingCustomer, isTrue);
      expect(t.closed, isFalse);
    });

    test('طلب لسه مفتحش محادثة', () {
      const t = OrderThread(
        requestId: 'r2',
        orderNumber: 'WD-1031',
        title: 'مطبخ',
        requestStatus: 'quoted',
      );
      expect(t.hasConversation, isFalse);
      expect(t.waitingCustomer, isFalse);
      expect(t.conversationId, isNull);
    });

    test('محادثة مقفولة', () {
      const t = OrderThread(
        requestId: 'r3',
        orderNumber: 'WD-0987',
        title: 'وحدة تلفزيون',
        requestStatus: 'delivered',
        conversationId: 'c3',
        conversationStatus: 'closed',
      );
      expect(t.closed, isTrue);
      expect(t.waitingCustomer, isFalse);
    });
  });

  group('chatStatusLabel', () {
    test('مستنيين ردك بلون البرتقالي', () {
      final (label, color) = chatStatusLabel('waiting_customer');
      expect(label, 'مستنيين ردك');
      expect(color, AppColors.brandOrange);
    });

    test('الحالة الافتراضية مفتوحة', () {
      expect(chatStatusLabel('open').$1, 'مفتوحة');
      expect(chatStatusLabel(null).$1, 'مفتوحة');
    });

    test('مقفولة', () {
      final (label, color) = chatStatusLabel('closed');
      expect(label, 'المحادثة اتقفلت');
      expect(color, AppColors.disabledText);
    });
  });
}
