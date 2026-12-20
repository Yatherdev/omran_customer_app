# تسليم المشروع — تطبيق عمران للعميل

| | |
|---|---|
| الريبو | `Yatherdev/omran_customer_app` — فرع `main` بس |
| آخر كوميت في الـ`main` قبل تسليم الملف | `69cfc58` |
| Flutter / Dart | 3.35.7 / 3.9.2 |
| الباك اند | مشروع Supabase واحد: `clmrgubicedylcdreqpc` (eu-west-1) |
| تاريخ الكتابة | ١٩ ديسمبر ٢٠٢٦ |

الملف مكتوب من الكود والقاعدة اللي في الريبو، مش من ذاكرة حد. كل رقم فيه محسوب من الملفات أو من استعلام قراءة على القاعدة.

---

## ١. نظرة عامة والطبقات

التطبيق بياخد طلب أثاث مخصص من «صورة الحيطة» لحد عقد موقّع ودفعة أولى متحققة وخط إنتاج متتابع، بالعربي وRTL. الحالة كلها محفوظة في Postgres وبتوصل للتطبيق بالـRealtime، فمفيش حاجة بتتقال في تليفون.

### تطبيق الموظفين ريبو منفصل

`omran_customer_app` ده تطبيق العميل بس. تطبيق الموظفين ريبو تاني، والاتنين شغالين على **نفس مشروع Supabase** ونفس الجداول والدوال والـStorage. يعني:

- أي تغيير في القاعدة بيأثر على التطبيقين، حتى لو الشغل هنا.
- دوال `staff_*` اللي في القاعدة مش من استخدام التطبيق ده، ومسيبة زي ما هي لأن تطبيق الموظفين بيعتمد عليها. متتشالش من غير تنسيق مع صاحب الريبو التاني.
- جدول أو عمود مش مستخدم هنا ممكن يكون مستخدم هناك. `20261222000006_hide_staff_room_notes.sql` مثال: العمود اتقفل للعميل واتفتح للموظف من RPC.

### الطبقات

| الطبقة | المكان | الدور |
|---|---|---|
| الأساس | `lib/core/` | `env.dart` (إعدادات البناء)، `theme/`، `formatters.dart` (الأرقام والتواريخ)، `payment_names.dart`، `workshop_info.dart`، `app_error_reporter.dart`، `app_recovery.dart`، `offline_status.dart`، `legal/` |
| الكِت | `lib/core/kit/` | `app_icons.dart`، `app_glyphs.dart`، `app_sections.dart` — أيقونات وأقسام مرسومة في الكود |
| البيانات | `lib/data/` | ريبو لكل نطاق (`request`, `quote`, `payment`, `journey`, `chat`, `delivery`, `account`, `finance`, `warranty`, `receipt`, `catalog`, `auth`) + `models.dart` + `app_bootstrap.dart` + `ops_config.dart` |
| الواجهة | `lib/presentation/features/` | ١٧ مجلد feature: `auth`, `auth_v2`, `home`, `request`, `requests`, `quote_doc`, `payment`, `journey`, `execution`, `chat`, `notifications`, `account`, `finance`, `glass`, `expert_notes`, `splash`, `system` |
| التنقل | `lib/presentation/navigation/` + `app.dart` | `go_router` بـshell route للأربع تابات + redirect gate للمصادقة |
| المشترك | `lib/widgets/` | `app_header.dart`، أزرار، شيتات، حقول |

الحالة: `flutter_riverpod` بمزوّدات مكتوبة بالإيد، مفيش codegen. الريبو مفيش فيه ORM: كل ريبو بينادي RPC أو جدول ويكبّت النتيجة على موديل مكتوب.

### أرقام

| | |
|---|---|
| ملفات Dart تحت `lib/` | ١٧٣ |
| شاشات (`*_screen.dart`) | ٤٨ |
| ملفات تست | ٤٦ (٢٩٨ تست بيمرّوا) |
| Goldens | ١٣ |
| ميجريشنات | ١٤٧ ملف SQL |
| دوال في `public` (غير الداخلية) | ١٠٨ |

### فين الحقيقة

| السؤال | الملف |
|---|---|
| العقد بين التطبيق والقاعدة | `docs/BACKEND_CONTRACT.md` |
| أنهي تعريف دالة هو الساري (الدوال اللي اتعرّفت أكتر من مرة) | `supabase/FUNCTIONS.md` |
| قواعد تطبيق الميجريشنات وقيم `app_config` | `supabase/migrations/README.md` |
| قرارات التصميم (٤ ADRs) | `docs/adr/` |
| حالة الشاشات | `docs/SCREEN_STATUS.md` (قديم — شوف §٤) |
| أسئلة مفتوحة | `docs/OPEN_QUESTIONS.md` |
| استرجاع قاعدة البيانات | `docs/runbooks/restore.md` |
| تصميم الواجهة المعتمد | `docs/design/OMRAN-UI-UX-v5.pdf` |

---

## ٢. قاعدة البيانات

### قواعد التعامل (مش اختيارية)

1. الميجريشنات forward-only وبتتطبّق بترتيب اسم الملف. **ملف مطبّق ميتعدّلش أبدًا**؛ أي تصحيح = ميجريشن جديد.
2. كل تغيير في القاعدة: يتكتب، يتجرّب جوه transaction ويرجع (rollback)، يتطبّق، وبعدين يتأكد باستعلام قراءة. مش «طبّقته وخلاص».
3. مفيش stack محلي ومفيش Docker على ماكينة التطوير. التطبيق على مشروع الـdev المستضاف:

```bash
export SUPABASE_DB_PASSWORD=...      # مع المالك
python tools/db.py supabase/migrations/<file>.sql
```

4. قيم `app_config` اللي وافق عليها المالك مالهاش غير مكان واحد (`20261214000026`) وبتتكتب بـ`do nothing` عشان ما تدوسش على قيمة غيّرها المالك من شاشة الإعدادات. `quote_terms_ar` فاضلة في `20261214000016` بس.
5. الدوال بتتكتب `security definer` + `set search_path = public`، والتحقق (الملكية، الدور، الحالة) بيتكتب **جوه الدالة**، لأن الـRLS بتتحاوز جوه الـdefiner.

### الميجريشنات بالمراحل

| المرحلة | الملفات | اللي عملته |
|---|---|---|
| الأساس | `20261205000001` – `00011` (١١) | الهوية والأدوار والصلاحيات والـaudit، الكتالوج، الطلبات والصور، الـStorage، `submit_request`، عروض السعر والمحادثات والعقود، منطقة الحساب، شاشات التنفيذ |
| العرض والرحلة | `20261206000012` – `00016` (٥) | `cancel_request`، سكيما عرض السعر ودواله، رحلة الطلب (إيصال، مراجعة، عقد، خط إنتاج) |
| auth v2 + الستاف + التنظيف | `20261207000001` – `00023` (٢٣) | أعلام المصادقة، `handle_new_user`، حذف الجداول القديمة، باك اند موحّد للعميل والموظف، إصلاح الانتقالات، إشعارات، محادثة v2، حجوزات وأنواع، ست جلسات قرارات (تسعير الكتالوج، ضمان، مراجعة داخلية، حذف كتالوج الاستيراد) |
| الأدوار وRLS | `20261208000024` – `00038` (١٥) | دور `resources`، Realtime للستاف، `admin_create_staff` و`admin_update_staff` بدل edge function، ثقوب RLS، ثقوب `role_permissions`، رحلة v2 (صور الأول)، أقسام v3، طلب متعدد الأوض |
| الطلب متعدد الأوض | `20261212000031` (١) | `requests_rooms`: طلب واحد فيه لستة أوض مرتبة |
| إصلاحات الستاف والظهور | `20261214000001` – `00026` (٢٦) | ظهور صور الموظف، «إرسال العرض» بينقل الحالة، المراجعة بتستنى العميل، رد الشكوى، إشعارات في الاتجاهين، الضمان عند التسليم، صلاحيات المدير، قيم `app_config`، إلغاء توزيع الطلبات على موظف واحد، حذف دوال ميتة، اسم مصدّر العرض |
| quote v2 والمراجعة الفنية | `20261215000023` – `20261216000009` (١٥) | ملاحظات المراجعة بالردود، صلاحية الـpin، طلبات إعادة تعيين كلمة السر، وضع الرحلة، شاشات الوحدة، تسعير الأوض، دوال العرض، قيم على مستوى الأوضة، ثلاث مراحل دفع والتزاماتها، العقود بالدفعات الحقيقية، جاهزية المكان لكل أوضة، حماية خيط المحادثة |
| الرحلة من الأحداث | `20261217000001` – `20261220000001` (٥) | `save_journey_rooms` بترانزاكشن واحدة، بيانات «حسابي المالي/ضماناتي/الإيصال»، القسم بيتحدد على السيرفر، الرحلة من الأحداث مش من `requests.status`، العنوان والطراز وفتح الأبواب |
| المرحلة صفر: حذف الميت | `20261221000001` – `00004` (٤) | حذف جداول بلا تبعيات، فك الـFKs القديمة، إعادة كتابة الدالتين اللي بتقرأ منها، حذف الجداول القديمة. **بالترتيب ده تحديدًا** |
| المرحلة ١/٢/٤ | `20261222000001` – `00011` (١١) | إعادة تطبيق أعمدة المراجعة، `functions_consolidated` (تعريف واحد لكل دالة متعددة التعريفات)، المسار الحرج للرحلة ورقم الطلب التلقائي، الفلوس والعقود (مدة الضمان، صلاحية العرض، موافقة الشروط، تقريب الدفعات، الضريبة)، وحدات الموظف، إخفاء ملاحظة الموظف، أعلام إيقاف الكتالوج، حلقات الستاف الناقصة، اعتماد الكتالوج والاختيار على أوضة، مدى الضمان، إقرار ردود المراجعة |
| آخر إصلاحات المراجعة | `20261222000012` – `00032` (٢١) | إشعار الموظف برد العميل، bucket مستقل لصور الشكاوى، سحب `anon` من ثلاث دوال، `request_expert_names` لصاحب الطلب، `respond_to_change` بتنفيذ واحد، إشعار واحد لكل قرار تعديل، تقليص سطح `anon`، وإرجاع `get_auth_flags` لـ`anon` عشان أعلام الدخول تتقري قبل تسجيل الدخول، و`username` للموظفين مع `staff_login_email`، قراءة مصفوفة الصلاحيات من القاعدة، هوامش العرض في دالة واحدة، ضمان الوحدات وسقف الاسترداد، صلاحيات أدوار الإنتاج، `view_all_customers` للمدير، إشعار العميل عند نشر مرحلة إنتاج، مفتاح `issue_contract` وربط دالتين بالمفتاح اللي بيوصفهم، مدة ضمان واحدة للعقد والكروت، مسار واحد لاعتماد إثبات الدفع، إشعار الموظفين بالشكوى الجديدة، حذف إثبات الدفع لصاحبه، وتحديث نص الشروط (تقسيم الدفع والضمان والصلاحية) |

ملاحظتان على الترتيب:

- `20261222000002_functions_consolidated.sql` بيعيد كتابة الدوال الفائزة، فلازم يتطبق بعد كل اللي قبله.
- في **رقم إصدار مكرر**: `20261208000036` موجود مرتين (`retire_no_kitchen_bundle` و`staff_request_media_all`). الاتنين مطبّقين. متتسمّاش غير عند أول `db reset` على بيئة جديدة — التفاصيل في `supabase/migrations/README.md`.

### الـRPCs ومين يحق له يناديها

| المجموعة | أمثلة | الحماية |
|---|---|---|
| العميل (authenticated) | `submit_request`, `submit_order`, `get_quote`, `quote_respond`, `sign_contract`, `submit_payment_proof`, `get_order_journey`, `get_order_contract`, `get_order_receipt`, `get_my_finance`, `get_my_warranties`, `my_complaints`, `my_due_payments`, `save_journey_rooms`, `respond_to_change`, `send_chat_message`, `request_expert_names`, `delete_my_account` | الملكية جوه الدالة: `can_view_request(id)` أو `owns_request(id)` أو `auth.uid()` |
| الموظف | `staff_save_quote`, `staff_send_quote`, `staff_get_quote`, `staff_record_delivery`, `staff_review_payment_proof`, `staff_list_tasks`, `staff_update_complaint`, `staff_unit_rooms`, `staff_quote_margins`, `staff_my_permissions`, `staff_permission_matrix`, `issue_order_contract`, `create_order_stage` | `is_staff()` أو `has_permission(...)` جوه الدالة |
| المالك بس | `admin_create_staff`, `admin_update_staff` | صف نشط في `staff_roles` بدور `owner` + `staff_members.is_active` |
| قبل الدخول (`anon`) | `request_password_reset`, `get_auth_flags`, `staff_login_email` | التلاتة بيتنادوا قبل وجود جلسة: إعادة تعيين كلمة السر، أعلام طرق الدخول اللي شاشة الدخول بتقراها، وتحويل `username` الموظف لإيميله عند الدخول. أي دالة تانية لـ`anon` = خطأ (ميجريشن `20261222000018`) |
| داخلية / تريجر | `handle_new_user`, `touch_updated_at`, `set_order_number`, `_transition_request_status`, `guard_*`, `enforce_color_approval`, `can_view_request`, `has_role`, `is_staff` | مش بتتنادى من التطبيق؛ بتشتغل من تريجر أو من دالة تانية |

كل استدعاءات الدوال من التطبيق في `lib/data/`؛ مفيش استدعاء SQL مباشر من الواجهة.

### اللي بيتقرر في القاعدة مش في التطبيق

- الأسعار والخصومات وتقريب الدفعات وجملة الضريبة.
- حالات الطلب والانتقالات المسموحة (`transition_request_status` + `guard_request_status`).
- صلاحية عرض السعر، مدى الضمان، نسب الدفعات الثلاثة (مفيش نسبة افتراضية في الكود).
- مين يشوف إيه (`can_view_request`).
- توليد الأرقام: `OM-` للطلب، `CT-` للشكوى، `RC-` للإيصال، رقم العقد.

التطبيق بيعرض اللي جاي من الدالة. لو الشاشة بتحسب فلوس بنفسها، دي باج.

---

## ٣. التشغيل

### أول ٣٠ دقيقة

```bash
git clone git@github.com:Yatherdev/omran_customer_app.git && cd omran_customer_app
flutter --version                  # لازم 3.35.7
flutter pub get
cp env/dev.example.json env/dev.json   # املأ SUPABASE_URL و SUPABASE_ANON_KEY
flutter run --dart-define-from-file=env/dev.json   # أو flutter run لوحده: قيم env.dart الافتراضية
```

### الملفات والإعدادات

| الملف | الاستخدام |
|---|---|
| `env/dev.example.json` | نموذج الـdev: `FLAVOR`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `DEV_BYPASS_PHONE`, `DEV_BYPASS_EMAIL`, `DEV_BYPASS_PASSWORD` |
| `env/dev.ci.json` | committed — الـCI بيبني بيه. مفاتيح مشروع الـdev |
| `env/prod.example.json` | نموذج الإنتاج: `FLAVOR`, `SUPABASE_URL`, `SUPABASE_ANON_KEY` بس |
| `env/dev.json` | محلي، مش في الريبو |

الـ`DEV_BYPASS_*` للدخول السريع في الـdev بس. أي ملف env فيه مفاتيح حقيقية مش بيتعمله commit.

### الأوامر

```bash
tools/check.sh analyze    # flutter analyze --no-fatal-infos
tools/check.sh test       # flutter test
tools/check.sh format     # dart format على الملفات المتغيرة
tools/check.sh all        # التلاتة

flutter build apk --debug --dart-define-from-file=env/dev.ci.json
flutter test --update-goldens     # بس بعد موافقة المالك على التصميم
```

### الـCI (`.github/workflows/ci.yml`)

كل push على `main` وكل PR:

1. Java 17 (مثبتة عمدًا — Kotlin 2.1 مش بيقرا Java 25).
2. Flutter 3.35.7 (مثبتة عمدًا — `analyze` والـgoldens بيتغيروا مع النسخة).
3. `flutter pub get`.
4. `tools/check.sh analyze`.
5. فحص الفورمات على الملفات المتغيرة بس — **مش بيفشّل الـCI** (الريبو كله مش منسّق).
6. `tools/check.sh test`.
7. بناء APK debug (من غير flavors).
8. رفع الـAPK كـartifact `omran-customer-dev-apk` (٣٠ يوم).

الـCI لازم يفضل أخضر. لو احمر، صلّحه قبل أي حاجة تانية. ملاحظة عملية: endpoint قايمة الـruns بيرجّع حالة قديمة؛ اقرأ الحالة من `commits/<sha>/check-runs` أو من `actions/runs/<id>/jobs`.

### القاعدة

```bash
python tools/db.py supabase/migrations/<file>.sql     # محتاج SUPABASE_DB_PASSWORD
```

`supabase/tests/` فيه اختبارات RLS وconstraints و`regression_functions.sql` (بصمة JSON لكل دالة متعددة التعريفات، تتقارن قبل وبعد أي توحيد). `supabase/seed/` بيانات dev بس.

---

## ٤. ديون معروفة وقرارات مفتوحة

بصراحة، من غير تجميل:

1. **سطح `anon` اتقلّص** (`20261222000018`). قبل الميجريشن كان ٢١ دالة عادية (غير التريجرات) عليها EXECUTE لـ`anon` عن طريق grant صريح + PUBLIC، منها `submit_request`, `reject_request`, `request_verification`, `ensure_request_conversation`, `add_photo_annotation`, `send_photo_annotations`، و`_notify` والمساعدات اللي بتبدأ بـ`_`. اتسحب كله، واللي فاضل لـ`anon` هي `request_password_reset` (شاشة «نسيت كلمة السر» بتشتغل قبل الدخول) و`get_auth_flags` (البند اللي تحت). دوال التريجر سيبتها زي ما هي: مش ممكن تتنادى مباشرة أصلًا، وفيها `handle_new_user` اللي مسار التسجيل بيعتمد على صلاحية PUBLIC بتاعتها.
   التحقق بعد التطبيق (تنفيذ حقيقي على مشروع الـdev): `anon` بقى ياخد `42501 permission denied` على `submit_request` و`has_role` و`get_auth_flags`، و`request_password_reset` لسه بيرجّع `{"ok": true}`؛ تسجيل حساب جديد نجح واتعمل له صف في `profiles` (يعني التريجر شغال)؛ وجلسة `authenticated` حقيقية نفّذت `get_auth_flags`, `get_public_config`, `get_my_finance`, `my_complaints`, `my_due_payments`, `request_expert_names` وقراءة `requests` بـRLS — كلها `200`، و`submit_request` وصل لمنطقه (`request_not_found`) مش لرفض صلاحية.
   و`get_auth_flags` رجعت لـ`anon` في `20261222000019`: شاشتا الدخول والتسجيل بتقراها قبل الجلسة، وكانت بتقع على `AuthFlags.fallback` (google=false) فتخفي زر Google. الدالة مش بترجّع داتا — بولينز عن طرق الدخول الأربعة. بعد الإذن، `anon` بقى ياخد القيم الحقيقية من `app_config` (`google=true`)، وزر Google رجع يظهر في الشاشتين (فيه تست للظهور والاختفاء في `test/auth/login_social_test.dart`). تحقق OAuth وقت الكتابة: Google مفعّل في المشروع وبعته `client_id` و`secret` موجودين؛ Facebook **مقفول** في إعدادات المشروع (`external_facebook_enabled=false`، ومفيش `client_id`) — ومش مشكلة دلوقتي لأن مفيش زر Facebook في الشاشتين أصلًا؛ العلم `auth_facebook_enabled` بيتقري ومش بيتعرض.
2. **`respond_to_change` ليها نسختين** (منخفض). النسخة القديمة (٢ أرغيومنت) مسيبة كـwrapper عمدًا، لأن تطبيق الموظفين مش متاح للتأكد إنه مش بيناديها. لو اتأكد إنها مش مستخدمة، تتشال في ميجريشن.
3. **تصنيف الشكوى نص عربي حر** (منخفض). `complaints.kind` عمود `text` بلا `check` ولا enum، والقيم هي ليبلات الواجهة نفسها (`'الطلب متأخر'`, `'المنتج فيه عيب'`, …). تغيير ليبل بيكسر تقارير قديمة.
4. **تغطية الـgoldens ناقصة** (متوسط). ١٣ golden مقابل ٤٨ شاشة. الشاشات القديمة متغطية بتستات widget بس، فأي تغيير في الليّاوت مش محروس.
5. **الدوكس قديمة** (منخفض). `README.md` لسه بيقول ٤٦ ميجريشن و١٠٧ ملف؛ الواقع ١٢٥ و١٧٣. `docs/SCREEN_STATUS.md` بيغطي ٢٨ شاشة من ٤٨.
6. **`dart format` مش مطبّق على الريبو كله** (منخفض). ١٦٠+ ملف مش منسّق بالمُنسّق الحالي. الـCI بيعرض الملفات المحتاجة تنسيق من غير ما يوقف البوابة. تطبيقه مرة واحدة قرار للمالك مش حاجة تتعمل في نص إصلاح.
7. **٧ تحذيرات `deprecated_member_use`** (منخفض). `analyze` بيمرر بـ`--no-fatal-infos`؛ التحذيرات قديمة مش من الشغل الأخير.
8. **`kShowMaterialCodes` ثابت compile-time** في `lib/presentation/features/quote_doc/quote_document.dart` وقيمته `true`، يعني عمود كود الخامة ظاهر في مستند العرض. شيله محتاج قرار + goldens جديدة.
9. **Edge function `create-staff` لسه في `supabase/functions/`** (منخفض). الـRPC `admin_create_staff` بقى البديل والتطبيق مش بينادي الـfunction. مسيبة لحد ما يتأكد إن مفيش حد تاني بيناديها.
10. **رقم إصدار ميجريشن مكرر** `20261208000036` و`20261215000024`. يتصلح عند أول reset على بيئة جديدة (التفاصيل في `supabase/migrations/README.md`). السجل الجديد في `supabase_migrations.schema_migrations` بيسجّل الملف التاني في كل زوج بلاحقة `-2` عشان يفضل مفتاح فريد.
11. **`request_expert_names`**: صلاحية الملكية متأكدة من قراءة التعريف (`can_view_request`) ومن الـgrants، لكن مش متجرّبة بـJWT حقيقي لعدم توفر حساب عميل في بيئة الاختبار.
12. **`ios/` و`web/` موجودين** بس مش مبنيين ولا متجربين. المنتج Android.
13. **هوامش العرض بقت في القاعدة** (`staff_quote_margins`)، وتطبيق الموظفين لسه بيحسبها في الدارت (٣ استعلامات + قسمة) لحد ما يتحوّل للدالة. الربط عند وكيل الموظفين.
14. **`carpenter` و`workshop_worker` بقى لهم `publish_stage_photos`** (`20261222000024`) — ده اللي بيطابق سلوكهم الحالي في مساحة «الإنتاج» (تسجيل مراحل بصورها وحذف صور). باقي شغلهم (تعديل موعد المرحلة، إغلاق المهام) بيتحقق بـ`is_staff()` جوه الدالة ومالوش مفتاح صلاحية، فمافيش زر هيتأثر.

15. **ست دوال بتتحقق من إن المستخدم موظف مش من صلاحية محددة** (`staff_record_delivery`, `submit_order_review`, `transition_request_status`, `staff_close_task`, `send_chat_message`, `staff_ack_review_reply`) — السبب إن مفيش مفتاح في `role_permissions` بيوصفهم، واللي بيشتغلوا بيهم (مساحة الموظف: expert وcustomer_service) كانوا هيفقدوا الشغل لو اتربطوا بأقرب مفتاح موجود. محتاجة مفاتيح في موديل الصلاحيات الأول. اللي اتربط خلاص: `create_order_stage` → `publish_stage_photos`، و`issue_order_contract` → `issue_contract` (مفتاح جديد للأدوار اللي بتصدر عقود فعلًا).

### قرارات محتاجة المالك

- `auth_facebook_enabled = true` في `app_config` بينما الـprovider مقفول في إعدادات المشروع. مفيش زر Facebook في الشاشتين دلوقتي، فمفيش أثر ظاهر — بس لو الزر رجع، العلم لازم يتظبط الأول.
- شيل wrapper `respond_to_change` (بند ٢) — محتاج تأكيد من صاحب ريبو الموظفين.
- تطبيق `dart format` على الريبو كله مرة واحدة (بند ٦) — diff كبير، أحسن في فرع لوحده.
- عمود كود الخامة في مستند العرض (بند ٨).
- توحيد الودجتس المكررة — يتعمل بس بعد golden بيثبت إن الشكل ما اتغيرش.

---

## ٥. خارج النطاق

الحاجات دي **مش** متعملة ومش معمول عليها شغل في الريبو ده:

- مفتاح توقيع الإصدار (keystore) وإعداد Google Play Console.
- بيئة الإنتاج: مشروع Supabase منفصل، `env/prod.json`، ونشر عليه.
- سياسة الخصوصية وشروط الاستخدام كصفحات منشورة (الموجود `lib/core/legal/` نصوص جوه التطبيق).
- ريبو تطبيق الموظفين — أي شغل فيه، وأي تعديل على دوال `staff_*` أو جداول بيستخدمها.
- قرارات البيزنس: الأسعار، نسب الدفعات، مدد الضمان، نصوص الشروط. مكانها `app_config` وشاشة إعدادات المدير، مش الكود.
- iOS وWeb كمنتجات.
- تحسين الأداء والـcaching (مفيش قياسات أداء متسجلة).
