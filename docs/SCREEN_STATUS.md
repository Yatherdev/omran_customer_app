# Screen status

One row per screen. Status: `todo`, `wip`, `done`. "Done" requires matching the PDF page, all states, widget + golden tests, and this file updated.

## Customer app (app)

| Screen | PDF page | Batch | Status | Tests |
|---|---|---|---|---|
| C1 Welcome | 13 | 1 | wip | widget smoke |
| C2 Sign up | 14 | 1 | wip | pending real SMS test |
| C3 Home | 15 | 1 | done | current-request card pending C19 data |
| C4 Category | 16 | 1 | done | title «اعملها بكام؟» per owner |
| C24 Look photos | 17 | 1 | done | work-type picker + per-category slots/hints; upload queue pending |
| C25 Choose factory | 18 | 1 | done | fabric kind filter added |
| C26 Factory catalog | 19 | 1 | done | |
| C27 Color detail | 20 | 1 | done | recolor preview is Batch 2 |
| C5 Light details | 21 | 1 | done | |
| C28 Summary and send | 22 | 1 | done | submit_request RPC |
| C29 Place photos | 23 | 1 | done | |
| C16 Guided camera | 24 | 1 | done | |
| C17 Photo review | 25 | 1 | done | |
| C6 Sent and status | 26 | 1 | done | |
| C18 Expert notes | 27 | 1 | done | pins + reply via RPC |
| C7 Quote | 28 | 1 | done | accept/reject/ask-change via quote_respond |
| C8 Availability/feasibility | 29 | 1 | done | request_verification button |
| C22 Alternatives | 30 | 2 | built | same-maker approved colors; adopt sends change_request |
| C10 Chat | 31 | 1 | done | conversations tab + chat screen |
| C11 Book visit | 32 | 2 | built | bookings table; day+slot picker |
| C12 Contract | 33 | 1 | done | approve via contract_approve RPC |
| C13 Payments | 34 | 2 | built | payments table; no card data |
| C19 My requests | 35 | 2 | done | pulled into Batch 1 |
| C14 Production tracking | 36 | 2 | built | production_stages timeline |
| C20 Stage photos | 37 | 2 | built | production_photos grouped by stage |
| C21 Change request | 38 | 2 | built | change_requests + ref photos |
| C15 Delivery and warranty | 39 | 2 | built | deliveries table; rating + warranty card |
| C23 Complaint/maintenance | 40 | 2 | built | complaints.request_id + TK- ticket no |
| A1 Login (email) | auth v2 | auth | built | widget smoke in test/widget_test.dart |
| A1-phone Login (disabled) | auth v2 | auth | built | tab draws «قريبًا», toast only, flag-gated |
| A2 Sign up | auth v2 | auth | built | widget pending |
| A3 Forgot password | auth v2 | auth | built | widget pending |
| A4 Email confirm | auth v2 | auth | built | widget pending |
| A5 Reset password | auth v2 | auth | built | widget pending |

C9 is deleted (replaced by C25-C27). Do not build.

## Staff app (apps/staff) - later session

S1-S21, O1-O9 per `docs/spec/07_BUILD_PLAN_TO_GOOGLE_PLAY.txt`.
