
**A Flutter customer app that takes a furniture order from "here is a photo of my wall" to a signed contract, a verified deposit, and a tracked production run, in Arabic, on a phone.**

---

## The problem

Ordering custom furniture in Egypt usually runs on WhatsApp voice notes and a paper notebook. The customer sends a photo, the workshop guesses a price from memory, the quote changes twice before anyone agrees on it, and nobody can say afterwards what was agreed, what was paid, or when it will be delivered. Both sides end up arguing from screenshots.

Omran is the customer side of a workshop management system built for that workflow. It replaces the informal thread with a state machine: a structured request with photos, dimensions, budget and material choices; a versioned quote the customer can accept, reject or ask to change; a contract with an electronic signature; a deposit paid by Vodafone Cash or InstaPay with an uploaded transfer receipt; and a production timeline the customer watches stage by stage. Every state change is recorded in Postgres and pushed to the app over Supabase Realtime, so the customer never has to ask "where is my order?" on a phone call.

The whole customer experience is Arabic and right-to-left, with Egyptian colloquial copy rather than formal MSA, because that is how the workshop's customers actually speak.

---

## At a glance

| | |
|---|---|
| **Client** | Flutter (Dart 3.9), Android first, iOS and web folders present |
| **State** | `flutter_riverpod` with handwritten providers (no codegen) |
| **Navigation** | `go_router` with a shell route for the four main tabs and a redirect gate for auth |
| **Backend** | Supabase: Postgres, Auth, Storage, Realtime, Edge Functions |
| **Data layer** | One repository class per domain, no ORM, typed models over the SQL contract |
| **Database** | 46 forward-only SQL migrations (~7.5k lines) including RLS policies, triggers and RPCs |
| **Code** | 107 Dart files, ~22k lines under `lib/` |
| **CI** | `flutter analyze` (strict), `dart format` check, widget and golden tests, debug APK build |
| **Docs** | Backend contract, screen status matrix, ADRs, changelog, open questions |

---

## Screenshots

> The screens below are the capture list for this README. No screenshots are committed yet, so the images are not embedded; the table keeps the intended shot for each screen so a capture session can follow it exactly.

| # | Screen | What the shot should show |
|---|---|---|
| 1 | Home | Greeting, current order card and category shortcuts |
| 2 | Request photos | A kitchen with three of five slots filled, one carrying a note |
| 3 | Quote document | A sent quote with several line items, availability labels and the total |
| 4 | Contract signature | The issued contract, then the signature sheet open |
| 5 | Payment proof | Receipt photo attached and the reference field filled |
| 6 | Production tracking | At least two stages with photos and dates |
| 7 | Chat | A real exchange with an image attachment |
| 8 | Account hub | Profile card plus the support rows |

**How to capture them**

Run the debug build on a 1080×2400 Android device or emulator with the system language set to Arabic, signed in to a seeded account that has one order in each state. Capture at the default text scale, no keyboard, no debug banner, and crop to the phone frame at 2x.

| # | Screen | Where it lives | What the shot should show |
|---|---|---|---|
| 1 | Home | `/home` | Greeting, current order card, category shortcuts |
| 2 | Request photos | `/request/:id/photos` | A kitchen with three of five slots filled, one carrying a note |
| 3 | Quote document | `/quote/:versionId` | A sent quote with several line items, availability labels and the total |
| 4 | Contract signature | `/order/:id/contract` | The issued contract, then the signature sheet open |
| 5 | Payment proof | `/pay/:requestId/proof` | Receipt photo attached and the reference field filled |
| 6 | Production tracking | `/order/:id/production` | At least two stages with photos and dates |
| 7 | Chat | `/chat/:conversationId` | A real exchange with an image attachment |
| 8 | Account hub | `/account` | Profile card plus the support rows |

Save them as `docs/screenshots/01-home.png` through `08-account.png`, the names the table above already points at. The intended design of every screen is in `docs/design/OMRAN-UI-UX-v5.pdf` (72 rendered pages in `docs/design/pages/`); match those layouts rather than redesigning anything for the capture.

---

## Features

### Requesting work

- **Ten furniture categories** seeded in the database: kitchens, bedrooms, kids, wardrobes, dining, living sets, TV units, storage, office and custom design.
- **Three work types**: counter tops, upholstery (fabric catalogs) and painting. Painting skips the factory and colour steps entirely, because there is no material to choose.
- **Per-category photo slots.** A kitchen asks for five named slots (overall shape, upper cabinets, counter and marble, lighting and details, island); every other category asks for one general shot. Each slot carries its own hint, optional note and multi-photo support.
- **Guided camera.** A three-shot flow that asks for the full wall, the corner, and the tape measure, with instruction text per shot, an automatic upload as each shot lands, and a gallery fallback.
- **Material selection** from workshop manufacturers and their approved colour catalog, with swatches, finish and thickness on the detail screen, plus a "request a sample" flag that reaches the workshop.
- **Dimensions, budget and installation context**: approximate or exact sizing, width/depth/height in cm, a budget range in EGP, floor number, elevator availability and free-text notes.
- **Drafts and resubmission.** Requests save as drafts and can be picked up later; a rejected request comes back with the expert's reason and can be edited and resubmitted.

### Quoting

- **Versioned quotes.** A quote holds an ordered list of versions with status (`draft`, `sent`, `accepted`, `rejected`, `expired`, `superseded`), validity window, payment terms, warranty terms, subtotal, transport, installation and total. Old versions stay readable, so "what did I agree to in April" has an answer.
- **Line items with two independent status axes.** Each item carries an availability status (in catalog, in stock, from supplier, pending verification, unavailable, discontinued, alternative suggested) and a feasibility status (feasible, feasible with conditions, needs technical review, needs design modification, not feasible with current capabilities, pending approval). The customer sees why a material is slow, not just that it is.
- **Customer response** through a dedicated RPC: accept, reject, or request changes with a reason, which moves the request back into negotiation rather than dead-ending it.
- **Verification request.** The customer can escalate a line item for a final confirmation, which creates a task in the workshop queue.
- **Alternatives.** When a colour is unavailable, the app offers approved colours from the same maker and lets the customer adopt one, which opens a change request.
- **Quote document with export.** A designed quote page rendered from the same data, exportable as a full-page PNG or a multi-page A4 PDF, then handed to the system share sheet so it can go to WhatsApp, email or Files. Text in the PDF is rasterised on purpose, so the layout cannot reflow on another device.

### Contract

- **Order contract issued by the workshop** with contract number, total, deposit, balance, product line, lead days, delivery date, warranty and replacement terms, and the Arabic terms text.
- **Snapshot, not a live view.** The contract is frozen at issue: later catalog or price edits cannot change what the customer signed.
- **Electronic signature in-app.** A signature sheet captures the Arabic name and device, and the RPC stores a signature hash alongside the signed timestamp, so the record shows what was signed and when.

### Payments

- **Deposit and balance** as separate payment rows with states `due`, `under_review`, `paid`, `rejected` and `cancelled`. The deposit percentage is configuration, seeded at 40%.
- **Three methods**: Vodafone Cash, InstaPay and cash at the workshop. Each has its own instruction screen with the workshop's number or address pulled from configuration, not hardcoded.
- **Transfer proof upload.** The customer photographs the receipt, adds a reference and submits; the payment moves to `under_review` and a high-priority task appears in the workshop queue. Rejections come back with a reason and can be resubmitted.
- **Cash at the workshop** books a visit slot instead of uploading a proof, with the slot list served by an RPC.
- **No card data anywhere.** The app never touches a card number; payment is a bank or wallet transfer plus a proof image.

### Production, delivery and after-sales

- **Five fixed production stages**: in workshop, manufacturing, finishing, assembly, handover, each with a date, an Arabic note and up to six photos per stage. The customer sees the photos as they are posted.
- **Live status timeline** on the request detail screen, derived from the request status rather than stored separately, so it cannot drift from the truth.
- **Order review round**: the workshop posts review notes before manufacturing, and the customer can accept or decline a proposed change that carries a price saving.
- **Delivery and warranty**: delivery date, rating from one to five, a written review, and a warranty window with start and end dates.
- **Complaints** linked to an order, with photos, a kind, and an auto-generated `TK-` ticket number.

### Talking to the workshop

- **Request-scoped conversations** with text, images and file attachments, opened from the request itself.
- **Internal staff notes** live in the same table behind an `internal` flag and are excluded from what the customer can read.
- **Expert photo notes.** The expert can annotate a customer photo and the customer can reply on that annotation, so "this corner, not that one" is a threaded note instead of a phone call.

### Account area

- Profile and contact details, saved addresses with a default, favourites, warranties, language preference, WhatsApp and call shortcuts to the workshop, complaint filing, legal and replacement-policy pages, and an in-app account deletion RPC.

### Trust and operations

- **Row level security on every table.** Customers read and write only their own rows; staff access is scoped by role (owner, management, expert, customer service, carpenter, workshop worker, resources) and by permission, not by a client-side check.
- **Server-side state machine.** Status changes go through a transition function that rejects illegal moves with `bad_transition`, and every change writes an append-only history row.
- **Append-only audit log** with no insert, update or delete policy for any client, asserted by a test.
- **Remote kill switches**: maintenance mode and a minimum build number, read at startup, plus feature flags for the auth providers.
- **Realtime everywhere it matters.** Customer screens subscribe to Postgres changes on requests, quotes, quote versions, payments, proofs, deliveries, conversations and messages, so a staff action shows up without a pull-to-refresh.

---

## Architecture

### Client: three layers, one direction

```
lib/
├── main.dart                 Supabase init, deep links (omran://), ProviderScope
├── core/                     env (dart-define), enums mirroring the SQL contract, formatters
├── data/                     models + one repository per domain, realtime helpers
└── presentation/
    ├── theme/                colour, type and spacing tokens, buildAppTheme()
    ├── brand/                wordmark and app icon as widgets (CustomPainter, no SVG runtime)
    ├── widgets/              shared components: buttons, cards, inputs, chips, photo slot, states
    └── features/             one folder per feature area
```

The rules the code actually follows:

- **Presentation reads providers, repositories own the queries.** Screens watch providers; providers call a repository; repositories own the SQL and RPC calls and return typed models. `lib/data` holds fourteen files, nine of them domain repositories. The two places a screen touches the client directly are narrow and deliberate: the chat send path and auth error mapping.
- **Providers are handwritten.** ADR 003 chose plain `flutter_riverpod` over `riverpod_generator`: no `build_runner` in the review loop, and repository classes stay pure Dart that can be tested without a container.
- **Route table in one place.** `lib/presentation/app.dart` declares every route, the auth redirect, and the `StatefulShellRoute` that keeps the four tabs alive with their own navigation stacks.
- **Enums are the contract.** `lib/core/enums.dart` mirrors the Postgres enums value for value, with a `fromDb` parser. A mismatch is a crash in review, not a silent wrong label.

### Request lifecycle

```
draft → submitted → in_review → awaiting_customer → quoted
      → negotiating → verification_requested → awaiting_contract
      → contracted → in_production → ready_for_delivery → delivered → closed
                                              ↘ cancelled (pre-contract) / rejected
```

Fifteen statuses, enforced in the database by `transition_request_status`. The customer enters that machine through a narrow set of RPCs (`submit_request`, `cancel_request`, `quote_respond`, `sign_contract`, `submit_order`, `submit_order_review`), and each one re-checks ownership before it writes.

### Backend: Postgres as the application server

```
Flutter app ──► Supabase Auth (email + password, email OTP, OAuth)
     │
     ├──► PostgREST reads  ──► RLS policies decide what a row means to this user
     ├──► RPC writes       ──► SECURITY DEFINER functions: validate, transition, notify
     ├──► Storage          ──► private buckets, signed URLs valid for one hour
     └──► Realtime         ──► postgres_changes on the tables a customer screen cares about
```

- **Sensitive writes are functions, not table inserts.** Order submission, quote response, payment proof, contract signature, stage logging, change decisions and account deletion all run inside `SECURITY DEFINER` functions that re-derive the caller from `auth.uid()` and re-check ownership. Direct table writes are limited to what RLS can express safely: drafts, addresses, favourites, messages, complaints, bookings.
- **Storage is private.** Every bucket is private, including `request-media`, `payment-proofs`, `order-stage-photos`, `chat-media`, `contracts`, `receipts`, `quotes` and the catalog buckets. The app reads them through one-hour signed URLs, and object paths are prefixed with the user id so a leaked path cannot be guessed across accounts.
- **Notifications are written by triggers.** Quote sent, contract issued, payment verified or rejected, stage added, chat reply, delivery done: each one lands as a row in `notifications` with Arabic title and body. The rows are there and the Realtime channel carries them; push delivery is the part still to be built.
- **One Edge Function**, `create-staff`, provisions staff accounts. It runs with the service role, so it checks that the caller is an active owner before it creates anything.
- **Forward-only migrations.** 46 timestamped files, applied in order, never edited after they are applied. `supabase/README.md` documents the workflow.

### Security model in one paragraph

Nothing the client says about itself is trusted. Role and permission checks live in SQL (`is_staff()`, `has_role()`, `has_permission()`, `can_view_request()`), RLS policies use them, and the RPCs use them again before writing. Financial fields (purchase price, margin, item costs) sit in tables the customer role has no policy on, so they are not merely hidden in the UI, they are unreachable. The audit log has no write policy for any client at all.

---

## Tech stack

| Concern | Choice | Why |
|---|---|---|
| UI | Flutter, Material 3 theme built from tokens | One codebase, and the design pack is Arabic typography heavy |
| State | `flutter_riverpod` | Providers compose; repositories stay plain classes |
| Routing | `go_router` | Typed paths, deep links, and a shell route that keeps tab state |
| Backend | Supabase (Postgres, Auth, Storage, Realtime) | The database is the source of truth and the rules live there |
| Realtime | `postgres_changes` subscriptions | Staff actions appear without polling |
| Camera | `camera` + `image_picker` | Guided capture, with a gallery fallback for users who prefer it |
| Images | `cached_network_image` behind one shared `AppImage` widget | Signed URLs, placeholders and failure states handled in one place |
| Documents | `pdf` + `share_plus` + `path_provider` | Quote export and native sharing, no server round trip |
| Deep links | `app_links` | Email confirmation and password recovery via `omran://auth/*` |
| Type | Bundled Noto Sans Arabic, Noto Kufi Arabic, Amiri, IBM Plex Sans Arabic | No runtime font download, correct Arabic shaping |
| Lint | `flutter_lints` + strict casts, inference and raw types | The analyzer is a gate, not a suggestion |

**Platform config:** Android `minSdk 26`, `compileSdk` and `targetSdk 36`, application id `com.omranco.customer`. One build, one app name («عمران»); environments differ only by the `--dart-define-from-file` values, so a dev install and a prod install share the package id and cannot sit side by side on the same device.

---

## Getting started

### Prerequisites

- Flutter 3.35 or newer (Dart 3.9), on the stable channel
- Android SDK with an emulator or a device on API 26+
- A Supabase project (free tier is enough), or access to the dev project
- Optional: the Supabase CLI, only if you want to deploy the Edge Function

```bash
flutter --version   # expect Dart >= 3.9.2
```

### 1. Clone and install

```bash
git clone https://github.com/Yatherdev/omran_customer_app.git
cd omran_customer_app
flutter pub get
```

### 2. Point the app at a Supabase project

The app reads its configuration at compile time from a JSON file passed with `--dart-define-from-file`, so each environment supplies its own project URL and key. `lib/core/env.dart` carries no defaults at all: a build without them stops at startup with a message naming what is missing, so nothing ever falls back to a development project by accident. Create your own file next to the templates:

```bash
cp env/dev.example.json env/dev.json
```

```json
{
  "FLAVOR": "dev",
  "SUPABASE_URL": "https://<your-project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<your publishable / anon key>"
}
```

`env/*.json` is gitignored except the two templates and the CI placeholder file. Only the publishable key belongs here; the service role key never does.

### 3. Set up the database

The backend is plain SQL, applied in order. `supabase/README.md` has the full workflow; the short version, with no local Docker stack:

```bash
export SUPABASE_DB_PASSWORD='...'          # from the project settings, never committed
python tools/db.py supabase/migrations/20261205000001_base_identity.sql
# then the rest in filename order, e.g. for f in supabase/migrations/*.sql; do python tools/db.py "$f"; done
```

`tools/db.py` connects through the dev project's transaction pooler (it needs `psycopg2`, and it reads the password from `SUPABASE_DB_PASSWORD` or `~/.omran_db_password`). Point its host and user at your own project, or apply the files with `psql` if you prefer.

Then load the seed data, using the same runner:

```bash
python tools/db.py supabase/seed/dev_categories_slots.sql
python tools/db.py supabase/seed/dev_catalog.sql
```

All migrations live in **`supabase/migrations/`** (46 files, `20261205000001` onward). `supabase/tests/` holds pgTAP tests for RLS and constraints. The Edge Function lives in `supabase/functions/create-staff/` and deploys with `supabase functions deploy create-staff`.

### 4. Run the app

```bash
flutter run --dart-define-from-file=env/dev.json
```

There are no Android product flavors, so `flutter run` and `flutter build apk` need no `--flavor`, and the APK lands at `build/app/outputs/flutter-apk/app-debug.apk`. The configuration flag is not optional: `flutter run` on its own has no project to talk to and stops at startup telling you to pass `--dart-define-from-file=env/dev.json`. `env/README.md` has the details.

Production builds use the same mechanism: copy `env/prod.example.json` to `env/prod.json`, fill it in, and run with `--dart-define-from-file=env/prod.json`.

### 5. Run the checks

```bash
tools/check.sh          # analyze + format check + tests
tools/check.sh analyze  # one step at a time
```

---

## Project structure

```
.
├── lib/
│   ├── core/                    env, SQL-mirrored enums, formatters, auth strings
│   ├── data/                    models + repositories (account, auth, catalog, chat,
│   │                            delivery, journey, payment, quote, request) + realtime
│   └── presentation/
│       ├── app.dart             every route, the auth gate, the tab shell
│       ├── theme/ brand/ widgets/
│       └── features/
│           ├── auth_v2/         login, signup, confirm, forgot, reset
│           ├── home/ requests/  tab shell, request list, request detail
│           ├── request/         the request wizard: category, photos, camera, catalog,
│           │                    colour, details, summary, sent
│           ├── quote_doc/       quote document, export, confirm sheet
│           ├── journey/         receipt, review, contract, production
│           ├── payment/         transfer instructions, proof, proof review, visit
│           ├── chat/ expert_notes/ account/ execution/ system/
│           └── splash/
├── supabase/
│   ├── migrations/              46 forward-only SQL files
│   ├── functions/create-staff/  Edge Function (owner-only staff provisioning)
│   ├── seed/                    dev catalog and category seeds
│   └── tests/                   pgTAP RLS and constraint tests
├── docs/
│   ├── BACKEND_CONTRACT.md      the SQL contract both apps build against
│   ├── TECHNICAL_INVENTORY.md   screens, tables, enums, permissions, gaps
│   ├── SCREEN_STATUS.md         one row per screen with its test status
│   ├── adr/                     architecture decision records
│   ├── design/                  UI/UX v5 PDF and 72 rendered pages
│   └── runbooks/                restore procedure
├── env/                         dart-define templates (real files gitignored)
├── tools/                       check.sh, db.py migration runner
├── test/                        widget tests, component tests, goldens
└── android/ ios/ web/
```

---

## Engineering practices

- **The database is documented as a contract.** `docs/BACKEND_CONTRACT.md` describes actors, the status machine, triggers, RPCs and permissions, and states that the migration wins if the two ever disagree. A staff app can be built against it without touching the customer app.
- **Decisions are recorded.** Three ADRs so far: single-app layout with layered `lib/`, the logo as Flutter widgets instead of SVG assets, and plain Riverpod over codegen. Each one lists the alternatives that were rejected and why.
- **The analyzer is strict.** `strict-casts`, `strict-inference` and `strict-raw-types` are on, and `dart format --set-exit-if-changed` is a CI step, so formatting is not a review topic.
- **Tests that earn their place.** Widget tests for the login screen, thirteen component tests for the design system with one golden covering the core components, and pgTAP tests asserting that RLS is enabled on every table, that the audit log has no write policies, and that the base seeds exist.
- **Screen status is tracked.** `docs/SCREEN_STATUS.md` lists every screen against its design page, its build state and its test state, so "is this done" is a file, not an opinion.
- **Known gaps are written down.** `docs/OPEN_QUESTIONS.md` and the gaps section of the technical inventory list what is unfinished on purpose rather than leaving it to be discovered.

---

## Status and roadmap

### Working today

- Email and password auth, email OTP confirmation, password reset, magic-link deep links, Google OAuth behind a flag.
- The full request wizard, including drafts, rejection with reason and resubmission.
- Quote viewing with versions, availability and feasibility statuses, accept / reject / request change, verification requests and alternatives.
- Quote document with PNG and A4 PDF export and native sharing.
- Order contract with electronic signature.
- Deposit and balance payments with Vodafone Cash, InstaPay or cash at the workshop, proof upload and staff review.
- Five-stage production tracking with photos, order review notes and change decisions.
- Delivery rating, warranty window, complaints with ticket numbers, chat with attachments, expert photo notes.
- Account area: profile, addresses, favourites, warranties, language, support shortcuts, legal pages, account deletion.

### In progress

- **English localisation.** The app is built locale-aware: a locale provider reads the profile language, `ar` and `en` are declared, and direction mirrors to LTR when English is selected. The copy itself is still hardcoded Arabic with no ARB files, so English is a partially built path rather than a finished feature.
- **Phone (SMS) sign-in.** The OTP flow and repository calls exist; the tab shows "coming soon" because the SMS provider is not configured on the dev project yet.
- **Push notifications.** The `notifications` table and the `devices` table with FCM tokens are in place and triggers write the rows, but nothing sends a push yet. Realtime keeps the open app current in the meantime.

### Next

- ARB extraction of the Arabic strings and a real English translation pass.
- Golden assertions for the five auth screens: the reference images are captured in `test/goldens/`, the comparisons are not wired up yet.
- FCM delivery for the notification rows that triggers already write.
- Offline draft queue (`drift` and `sqlite3_flutter_libs` are in the dependency list but not wired into the app yet).
- Vector text in the exported quote PDF instead of rasterised bands, so the file is searchable.
- The staff app, against the same database and the same contract document.
- Play Store release pipeline: upload keystore in CI, signed release build, restore runbook filled in and tested.

### Explicitly out of scope for this repo

- Staff-side screens. Only the SQL, RPCs and the staff provisioning function live here; the staff UI is a separate app that does not exist yet.
- Real payment gateway integration. Payment is transfer plus proof review, by design, matching how the workshop already collects money.

---

## Author

**Ahmed Yasser Elsayed**

- GitHub: [github.com/Yatherdev](https://github.com/Yatherdev)
- Portfolio: [yatherdev.github.io/my-Portfolio](https://yatherdev.github.io/my-Portfolio/)
- LinkedIn: [linkedin.com/in/ahmed-yasser-276423397](https://linkedin.com/in/ahmed-yasser-276423397)

The whole stack in one repository: the Flutter client, the Postgres schema, the RLS model, the migration pipeline, and the documents that keep them in sync.
