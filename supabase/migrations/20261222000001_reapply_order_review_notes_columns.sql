-- Corrective: re-apply the order_review_notes column additions from
-- 20261215000023_review_notes_rooms_photos_replies.sql.
--
-- The live table ended up with 5 columns instead of the expected set —
-- room_id, photo_id, pin_x and pin_y are missing. order_review_note_replies
-- (the other object in that migration) does exist, so only the
-- order_review_notes changes are re-applied here, verbatim and idempotent.

begin;

alter table public.order_review_notes
  add column if not exists room_id uuid
    references public.request_rooms (id) on delete set null,
  add column if not exists photo_id uuid
    references public.request_photos (id) on delete set null,
  add column if not exists pin_x numeric(5,4),
  add column if not exists pin_y numeric(5,4);

alter table public.order_review_notes
  drop constraint if exists review_notes_pin_check;
alter table public.order_review_notes
  add constraint review_notes_pin_check check (
    (pin_x is null or (pin_x >= 0 and pin_x <= 1)) and
    (pin_y is null or (pin_y >= 0 and pin_y <= 1)) and
    (pin_x is null or photo_id is not null));

create index if not exists review_notes_room_idx
  on public.order_review_notes (review_id, room_id);
create index if not exists review_notes_photo_idx
  on public.order_review_notes (photo_id);

commit;
