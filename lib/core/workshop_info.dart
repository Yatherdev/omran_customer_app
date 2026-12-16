/// بيانات الشركة الحقيقية.
/// بتستخدم كـfallback لما app_config يرجع فاضي أو قيمة TODO-OWNER،
/// من غير أي تغيير في الداتابيز.
abstract final class WorkshopInfo {
  static const String name = 'عمران للأثاث والتصنيع';
  static const String address = 'طريق جمصة الساحلي، الروضة، طلخا، الدقهلية';
  static const String hours =
      'من ٩ صباحًا حتى ٨ مساءً، من السبت إلى الخميس، والجمعة أجازة';

  /// الأرقام زي ما تظهر للعميل (أرقام عربية).
  static const String phone1 = '٠١٥٠٧١١٦٣١٥';
  static const String phone2 = '٠١٠٦٥٧٥٧٧٧٣';

  /// نفس الأرقام بأرقام لاتينية، للاتصال والواتساب فقط
  /// (رابط tel: و wa.me مش بيفهم الأرقام العربية).
  static const String phone1Dial = '01507116315';
  static const String phone2Dial = '01065757773';
  static const String whatsappDial = '201507116315';

  /// فودافون كاش وإنستاباي.
  static const String vodafoneCash = '٠١٥٠٧١١٦٣١٥';
  static const String vodafoneCashDial = '01507116315';
  static const String instapay = '٠١٥٠٧١١٦٣١٥';
  static const String instapayDial = '01507116315';
}
