// أسماء الدفعات في مكان واحد.
//
// العميل بيشوف «الدفعة الأولى / دفعة التصنيع / دفعة التسليم»، والستاف بيستخدم
// نفس الأسماء، فالاسم مش بيتكتب في أكتر من مكان في التطبيق.
library;

/// اسم الدفعة اللي بيتعرض للعميل والستاف.
String paymentKindTitle(String kind) => switch (kind) {
      'deposit' => 'الدفعة الأولى',
      'making' => 'دفعة التصنيع',
      'delivery' => 'دفعة التسليم',
      'balance' => 'الباقي',
      _ => 'دفعة',
    };

/// إمتى الدفعة بتتطلب — السطر الصغير تحت الاسم.
String paymentKindStage(String kind) => switch (kind) {
      'deposit' => 'عند الاعتماد',
      'making' => 'وقت التصنيع',
      'delivery' => 'عند التسليم',
      _ => '',
    };

/// اسم الدفعة بالإنجليزي — نفس المفاتيح، نفس الترتيب.
String paymentKindTitleEn(String kind) => switch (kind) {
      'deposit' => 'First payment',
      'making' => 'Manufacturing payment',
      'delivery' => 'Delivery payment',
      'balance' => 'Balance',
      _ => 'Payment',
    };

/// إمتى الدفعة بتتطلب — بالإنجليزي.
String paymentKindStageEn(String kind) => switch (kind) {
      'deposit' => 'On approval',
      'making' => 'During manufacturing',
      'delivery' => 'On delivery',
      _ => '',
    };

/// الاسم اللي بيتعرض حسب اللغة.
String paymentKindTitleFor(String kind, {required bool isArabic}) =>
    isArabic ? paymentKindTitle(kind) : paymentKindTitleEn(kind);

/// سطر «إمتى» حسب اللغة.
String paymentKindStageFor(String kind, {required bool isArabic}) =>
    isArabic ? paymentKindStage(kind) : paymentKindStageEn(kind);
