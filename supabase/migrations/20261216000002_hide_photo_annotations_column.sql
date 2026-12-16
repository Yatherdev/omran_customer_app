-- Take the pins column away from every app client. From here on the only way to
-- read a pin is request_photo_annotations() or get_order_review_v2(), which run as
-- the function owner and enforce who sees what.
-- Apply ONLY after the customer app (Step 2) and the staff app (Step 6) read
-- through those functions; both ship before this file runs.

begin;

revoke select on public.request_photos from authenticated;
revoke select on public.request_photos from anon;

grant select (
  id, request_id, slot_key, kind, storage_path, thumb_path,
  note, sort, uploaded_by, created_at, room_index, room_id
) on public.request_photos to authenticated;

commit;

-- ROLLBACK (comment only, never run):
-- grant select on public.request_photos to authenticated;
