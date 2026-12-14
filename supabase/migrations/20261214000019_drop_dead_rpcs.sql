-- Dead RPC cleanup. Eight functions were executable by every signed-in
-- account with no caller in either app:
--
--   verify_payment_proof    -> staff_review_payment_proof
--   contract_approve        -> sign_contract            (already dropped)
--   update_order_stage      -> create_order_stage
--   get_visit_slots         -> get_free_booking_slots   (already dropped)
--   book_workshop_visit     -> book_slot                (already dropped)
--   cancel_workshop_visit   -> cancel_booking           (already dropped)
--   staff_assign_expert     -> dead: orders are not assigned
--   staff_release_untouched_orders -> dead: same reason
--
-- NOTE: signatures below are the LIVE ones (verified against pg_proc);
-- the phases doc had two of them wrong. Numbered ...019 (doc said ...016).

drop function if exists public.verify_payment_proof(uuid, boolean, text);
drop function if exists public.contract_approve(uuid);
drop function if exists public.update_order_stage(uuid, date, text);
drop function if exists public.get_visit_slots(date);
drop function if exists public.book_workshop_visit(uuid, timestamptz);
drop function if exists public.cancel_workshop_visit(uuid);
drop function if exists public.staff_assign_expert(uuid, uuid);
drop function if exists public.staff_release_untouched_orders(uuid);
