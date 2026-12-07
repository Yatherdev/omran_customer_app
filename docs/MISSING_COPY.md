# Missing copy — auth screens (TODO-COPY)

Every string below ships as written in `lib/core/auth_strings.dart` and awaits
owner approval or replacement, per `omran-auth-prompt-v2` section 8. Read in
one pass and change what needs changing.

## Screen strings

| Key | Arabic | Screen |
|---|---|---|
| auth.login.title | مرحبًا بعودتك! | A1 |
| auth.tab.phone | موبايل | A1 |
| auth.tab.email | إيميل | A1 |
| auth.tab.soon | قريبًا | A1 |
| auth.field.email | الإيميل | all |
| auth.field.email.hint | إيميلك | A1, A3 |
| auth.field.password | الباسورد | A1 |
| auth.field.password.hint | الباسورد | A1 |
| auth.action.forgot | نسيت الباسورد؟ | A1 |
| auth.action.show | إظهار | all |
| auth.action.hide | إخفاء | all |
| auth.cta.login | دخول | A1 |
| auth.divider.or | أو | A1, A2 |
| auth.footer.no_account | ليس لديك حساب؟ | A1 |
| auth.footer.signup | إنشاء حساب | A1 |
| auth.phone.label | رقم الموبايل | A1p |
| auth.phone.hint | 100 123 4567 | A1p |
| auth.phone.cta | إرسال الكود | A1p |
| auth.phone.note | هيتفعّل الدخول بالموبايل قريب. استخدم الإيميل دلوقتي. | A1p |
| auth.phone.toast | الدخول بالموبايل هيتفعّل قريب | A1 |
| auth.signup.title | أهلاً بيك في عمران | A2 |
| auth.field.name | الاسم | A2 |
| auth.field.name.hint | الاسم اللي تحب نناديك بيه | A2 |
| auth.field.password.hint.signup | باسورد من ٨ أحرف | A2 |
| auth.rule.password | ٨ أحرف على الأقل | A2 |
| auth.cta.signup | إنشاء الحساب | A2 |
| auth.footer.have_account | عندك حساب؟ | A2 |
| auth.footer.login | تسجيل الدخول | A2 |
| auth.terms.prefix | بإنشاء الحساب أنت موافق على | A2 |
| auth.terms.terms | شروط الاستخدام | A2 |
| auth.terms.and | و | A2 |
| auth.terms.privacy | سياسة الخصوصية | A2 |
| auth.forgot.title | نسيت الباسورد؟ | A3 |
| auth.forgot.sub | اكتب الإيميل اللي سجّلت بيه وهنبعتلك رابط ترجع بيه لحسابك. | A3 |
| auth.forgot.cta | ابعت رابط الاستعادة | A3 |
| auth.forgot.cta.sent | اتبعت | A3 |
| auth.forgot.note | الرابط صالح ٣٠ دقيقة ولمرة واحدة. | A3 |
| auth.forgot.note.sent | بعتنالك رابط على | A3 |
| auth.confirm.title | أكّد إيميلك | A4 |
| auth.confirm.sub | بعتنالك كود ٦ أرقام على | A4 |
| auth.confirm.resend_in | إعادة الإرسال بعد | A4 |
| auth.confirm.resend | إعادة إرسال الكود | A4 |
| auth.confirm.change | غيّر الإيميل | A4 |
| auth.confirm.cta | تأكيد | A4 |
| auth.confirm.note | لو الكود مش واصل، بص في مجلد الإعلانات الأول. | A4 |
| auth.confirm.incomplete | أدخل الكود كاملًا | A4 (added; prompt gave no string) |
| auth.reset.title | باسورد جديد | A5 |
| auth.reset.sub | اختار باسورد جديد، وهتسجّل دخول تلقائيًا بعد الحفظ. | A5 |
| auth.reset.field.new | الباسورد الجديد | A5 |
| auth.reset.field.confirm | تأكيد الباسورد | A5 |
| auth.reset.rule | ٨ أحرف على الأقل، وفيه حرف كبير ورقم | A5 |
| auth.reset.cta | احفظ الباسورد | A5 |
| auth.reset.cta.recover | ابعت رابط جديد | A5 |

## Validation strings AUTH-V*

| Key | Arabic |
|---|---|
| AUTH-V01 | اكتب إيميلك |
| AUTH-V02 | الإيميل ده مش صحيح |
| AUTH-V03 | اكتب الباسورد |
| AUTH-V04 | اكتب اسمك |
| AUTH-V05 | الاسم قصير جدًا |
| AUTH-V06 | اختار باسورد |
| AUTH-V07 | الباسورد لازم ٨ أحرف على الأقل |
| AUTH-V08 | الباسورد لازم فيه حرف كبير ورقم |
| AUTH-V09 | أكّد الباسورد |
| AUTH-V10 | الباسوردين مش زي بعض |

## Error strings AUTH-*

| Key | Arabic |
|---|---|
| AUTH-01 | بيانات الدخول مش صحيحة. راجع الإيميل والباسورد |
| AUTH-02 | الإيميل ده لسه مش متأكد منه. بعتنالك كود جديد |
| AUTH-03 | محاولات كتير. استنى شوية وجرب تاني |
| AUTH-04 | مفيش اتصال بالإنترنت. جرب تاني |
| AUTH-05 | حصلت مشكلة. جرب تاني |
| AUTH-06 | الدخول بالموبايل هيتفعّل قريب |
| AUTH-07 | الإيميل ده مسجل قبل كده. سجّل دخول |
| AUTH-08 | الباسورد ضعيف. جرب باسورد أقوى |
| AUTH-11 | بعتنالك رابط على |
| AUTH-12 | مفيش إيميل بالعنوان ده |
| AUTH-13 | استنى شوية قبل ما تبعت تاني |
| AUTH-14 | مش قادرين نبعت الإيميل دلوقتي. جرب تاني |
| AUTH-15 | الكود غلط. جرب تاني |
| AUTH-16 | الكود انتهت صلاحيته. اطلب كود جديد |
| AUTH-17 | محاولات كتير. استنى دقيقة وجرب تاني |
| AUTH-18 | الرابط انتهت صلاحيته. اطلب رابط جديد |
| AUTH-19 | الباسورد مرفوض. جرب باسورد تاني |
| AUTH-20 | الباسورد الجديد لازم يختلف عن القديم |
| AUTH-21 | انتهت الجلسة. سجّل دخول تاني |
