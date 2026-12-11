# Open questions

Seeded from the spec pack. Safe defaults sit behind feature flags until the owner resolves each item before release.

| # | Question | Current default | Status |
|---|---|---|---|
| Q1 | Application ids / deep-link schemes (`com.woodco.omran`, `com.woodco.omran.staff`, `omran://`, `omranstaff://`) | Proposal in use; verify no conflicts before release | open |
| Q2 | Google Play account type (personal vs org) - affects closed-test rule | Owner creates account | open |
| Q3 | Currency display format `12,500 ج.م` and tax on quotes | EGP, `ج.م`, no tax line until decided | open |
| Q5 | Firebase project + `google-services.json` (FCM, Crashlytics) | Not configured; push/crash reporting stubbed | open |
| Q6 | AI provider, key, budget | `ai_review_enabled` flag OFF; manual mode | open |
| Q7 | Contract legal template | Placeholder template marked "نموذج تجريبي، غير معتمد قانونياً" | open |
| Q8 | Inventory/purchasing scope | No tables; screens S14/S15 deferred | open |
| Q9 | Workshop capability UI | Tables created, no UI in v1; feasibility manual | open |
| Q10 | Legal texts (contract, privacy, e-invoice) | Lawyer required | open |
| Q11 | Supabase plan / PITR backups | Daily backups assumed; restore runbook written | open |
| Q15 | `areas` list for customer profile | Free text for now | open |
| Q16 | First real factory catalog file for import test | Synthetic CSV until provided | open |
| Q17 | Terms/privacy URLs for C2 links | Placeholder routes; hide links until URLs exist | open |
| Q23 | Store title «عمران من وود» and trademark check | Proposal in use | open |
| - | `app_config.expected_response_hours` value | Hidden when blank | open |
| - | `app_config.payment_instructions_ar` | Hidden when empty | open |
| - | `home_visit_enabled` flag | OFF | open |
| - | Non-kitchen `category_photo_slots` defaults | Minimal default set; owner edits | open |
| - | SMS provider for phone OTP in production | Supabase test numbers in dev | open |
| - | Warranty duration/coverage | Stored as expert-entered text; no default | open |
| - | C22 price delta per alternative | Hidden until sell-price data exists; alternatives send change_request instead | open |
| - | C4 «عدد التصميمات المرجعية» per category | Not tracked; count omitted from row cards | open |
| - | C15 e-signature drawing | Confirm button only; signature_path column ready | open |
| - | Booking staff confirmation flow | Customer requests slot; staff confirms via staff app (not built) | open |
| - | Auth v2: `assets/lottie/omran_mark.json` was not shipped; intro plays via the spec-5d CustomPainter fallback (same timeline). Owner to supply the Lottie or approve the fallback | Fallback in use | open |
| - | Auth v2: prompt says `wood://` deep links; app scheme is `omran://` so redirects are `omran://auth/confirm|reset|callback`. Supabase redirect allow-list + email templates must match | `omran://` in use | open |
| - | Auth v2: prompt puts flags in `app_config`; implemented in existing `feature_flags` table behind anon-safe `get_auth_flags()` RPC | feature_flags | open |
| - | Auth v2: font is IBMPlexSansArabic per prompt but only Regular+Bold are bundled; weight 600 renders as Bold (nearest bundled, spec 3b) | Bundled weights | open |
| - | Auth v2: Arabic-Indic digits on auth screens only; rest of app unchanged (conflicts with MASTER_RULES section 1, owner decision 2026-12-07) | Auth screens only | open |
| - | Auth v2: Supabase dashboard settings needed - mailer_otp_exp 1800, password policy (min 8, upper+digit, no symbol), redirect allow-list, Google/Facebook providers enabled | Not verified | open |
| - | Auth v2: email templates (confirm signup with {{ .Token }} code + link, reset password) need Arabic copy in Supabase dashboard | Not set | open |
| - | Auth v2: existing phone-OTP accounts have no email and cannot use the new email login until they add one in بياناتي | phone_auth_enabled flag exists but UI is email-only | open |
| - | Auth v2: ARB localization not implemented; strings live in `lib/core/auth_strings.dart` (TODO-COPY list in docs/MISSING_COPY.md) | Constants file | open |
