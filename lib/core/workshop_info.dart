/// بيانات الشركة — fallback لما app_config يرجع فاضي أو placeholder،
/// من غير أي تغيير في الداتابيز.
abstract final class WorkshopInfo {
  static const String name = 'عمران للأثاث والتصنيع';
  static const String address = 'طريق جمصة الساحلي، الروضة، طلخا، الدقهلية';
  static const String hours =
      'من ٩ صباحًا حتى ٨ مساءً، من السبت إلى الخميس، والجمعة أجازة';

  /// نفس البيانات بالإنجليزي للعميل الأجنبي: الاسم والعنوان والمواعيد.
  /// العربي فوق هو الأصل، وده نسخة جنبه مش بديل عنه.
  static const String nameEn = 'Omran Furniture and Manufacturing';
  static const String addressEn = 'Gamasa coastal road, El Rawda, Talkha, Dakahlia';
  static const String hoursEn = '9 am to 8 pm, Saturday to Thursday. Friday is a day off';

  /// الأرقام زي ما تظهر للعميل (أرقام عربية).
  static const String phone1 = '01507116315';
  static const String phone2 = '01065757773';

  /// نفس الأرقام بأرقام لاتينية، للاتصال والواتساب فقط
  /// (رابط tel: و wa.me مش بيفهم الأرقام العربية).
  static const String phone1Dial = '01507116315';
  static const String phone2Dial = '01065757773';
  static const String whatsappDial = '201507116315';

  /// فودافون كاش وإنستاباي.
  static const String vodafoneCash = '01507116315';
  static const String vodafoneCashDial = '01507116315';
  static const String instapay = '01507116315';
  static const String instapayDial = '01507116315';
}
