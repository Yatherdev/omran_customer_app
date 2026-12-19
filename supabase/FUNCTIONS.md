# Database functions — canonical definitions

Several functions were defined in multiple migrations, which let older
versions silently win or lose fixes depending on apply order. This file
records, for every multiply-defined function, how many definitions exist and
which migration currently wins (the newest one).

`20261222000002_functions_consolidated.sql` re-states each winning definition
verbatim, callees before callers. **It changes no behaviour** — it is the
single unambiguous reference. Any future fix to one of these functions must
be applied in a NEW migration; do not edit applied files.

| Function | Definitions | Winning file |
|---|---|---|
| `submit_request` | 8 | `20261220000001_request_address_style_question.sql` |
| `can_view_request` | 5 | `20261214000013_staff_visibility_by_role.sql` |
| `submit_order` | 5 | `20261216000007_three_payment_obligations.sql` |
| `get_order_review` | 5 | `20261215000024_review_notes_room_replies.sql` |
| `get_quote` | 4 | `20261216000006_three_payment_stages.sql` |
| `transition_request_status` | 4 | `20261219000001_journey_events.sql` |
| `get_order_contract` | 3 | `20261216000008_contract_payments.sql` |
| `get_order_stages` | 3 | `20261219000001_journey_events.sql` |
| `get_order_journey` | 3 | `20261220000001_request_address_style_question.sql` |
| `save_journey_rooms` | 3 | `20261220000001_request_address_style_question.sql` |
| `staff_save_quote` | 3 | `20261216000006_three_payment_stages.sql` |
| `staff_send_quote` | 3 | `20261216000004_quote_flow_rpcs.sql` |
| `staff_update_complaint` | 3 | `20261214000004_complaint_staff_note.sql` |
| `staff_record_delivery` | 3 | `20261218000001_glass_features.sql` |
| `_task_on_chat_message` | 3 | `20261207000009_chat_trigger_fixes.sql` |

## Phase 1.3 regression harness

`supabase/tests/regression_functions.sql` exercises each function against a
fixed fixture and records JSON output; run it before and after applying the
consolidation migration — outputs must be byte-identical.
