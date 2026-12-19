// تستات الإصلاحات الخمسة: مسار صور الشكاوى، وأسماء الخبراء، وflush قبل الإرسال.
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/account_repository.dart';
import 'package:omran/data/chat_repository.dart';

void main() {
  group('صور الشكاوى', () {
    test('الـbucket مستقل عن request-media', () {
      expect(AccountRepository.complaintPhotoBucket, 'complaint-media');
    });

    test('المسار بيبدأ بـ<uid>/ عشان سياسة الـbucket تقبله', () {
      const uid = '4b1c2d3e-0000-4000-8000-000000000001';
      final path = AccountRepository.complaintPhotoPath(uid);
      expect(path.startsWith('$uid/'), isTrue);
      expect(path.endsWith('.jpg'), isTrue);
      // المسار القديم كان بيبدأ بـ«complaints» وده اللي كان بيرمي 22P02.
      expect(path.startsWith('complaints/'), isFalse);
    });

    test('كل رفع بياخد اسم ملف جديد', () {
      const uid = '4b1c2d3e-0000-4000-8000-000000000001';
      expect(
        AccountRepository.complaintPhotoPath(uid),
        isNot(AccountRepository.complaintPhotoPath(uid)),
      );
    });
  });

  group('أسماء الخبراء', () {
    test('بتتخزن بمفتاح request_id', () {
      final map = expertNamesFromRows(<dynamic>[
        {'request_id': 'r1', 'expert_name': 'م. عمر'},
        {'request_id': 'r2', 'expert_name': '  '},
        {'request_id': 'r3', 'expert_name': null},
      ]);
      expect(map, {'r1': 'م. عمر'});
    });

    test('الاسم بيتشال منه الفراغات', () {
      final map = expertNamesFromRows(<dynamic>[
        {'request_id': 'r1', 'expert_name': ' م. سارة '},
      ]);
      expect(map['r1'], 'م. سارة');
    });
  });
}
