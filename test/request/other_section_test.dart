// «أخرى» زي أي قسم بالظبط (قرار أحمد): مقاسات وأسئلة وميزانية، مش مسار قصير.
// وكارت القسم بيكتب وصف بكلام العميل، مش تعداد «٣ حقول · سؤالين».
//
// شغّله بـ: flutter test test/request/other_section_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/request/section_content.dart';
import 'package:omran/core/kit/app_sections.dart';

void main() {
  final other = omranSections.firstWhere((s) => s.id == 'other');

  test('كارت «أخرى» بيوصف القسم بكلام العميل', () {
    expect(other.caption, 'أي حاجة مش من الأقسام: كرسي، رف، أي حاجة');
    expect(other.captionOverride, isNull);
  });

  test('«أخرى» ليه حقول مقاسات زي أي قسم', () {
    final fields = fieldsForRoom(other.title);
    expect(fields, hasLength(3));
    expect(fields.map((f) => f.label), contains('الحوائط'));
  });

  test('كل كارت قسم بيوصف القسم، مفيش تعداد حقول وأسئلة', () {
    for (final section in omranSections) {
      expect(section.caption.trim(), isNotEmpty, reason: section.title);
      expect(section.caption, isNot(contains('حقل')), reason: section.title);
      expect(section.caption, isNot(contains('سؤال')), reason: section.title);
      expect(section.caption, isNot(contains('صورة وملاحظات')),
          reason: section.title);
    }
  });

  test('مفيش قسم بيفتح على مقاسات فاضية', () {
    for (final section in omranSections) {
      // «فرش أثاث كامل» بطاقة على الرئيسية، مش قسم في الشبكة.
      if (section.id == 'full_furnishing') continue;
      expect(fieldsForRoom(section.title), isNotEmpty, reason: section.title);
    }
  });
}
