-- ---------------------------------------------------------------------------
-- Two rooms of the same category, and measurements per room.
--
-- Rule: every row belongs to exactly one request. Nothing is shared between
-- requests. Both tables carry request_id and RLS on public.owns_request.
--
-- Two problems this fixes:
--   1. request_rooms had unique (request_id, category_id), so the second room
--      of the same category could not have a row — it existed only inside
--      requests.rooms (jsonb) and the staff app never saw it.
--   2. request_field_values had no room column, so a multi-room order kept its
--      measurements only in the jsonb payload.
--
-- After this migration:
--   * request_rooms.room_key identifies a room inside its request+category:
--     '' for the first room of a category, '<category_id>#<n>' for the rest.
--     Uniqueness becomes (request_id, category_id, room_key). Existing rows
--     are all '' and keep matching the same unique key they had before.
--   * request_field_values.room_id points at the request_rooms row of the same
--     request. Deleting a room deletes its measurements (on delete cascade).
--     Uniqueness is per room: (request_id, room_id, field_key), and
--     (request_id, field_key) for request-level rows (room_id is null).
--
-- sort, notes_ar and saveRoomNote are not touched.
-- ---------------------------------------------------------------------------

alter table public.request_rooms
  add column if not exists room_key text not null default '';

comment on column public.request_rooms.room_key is
  'Room key inside the request: empty for the first room of a category, <category_id>#<n> for the next ones.';

-- Drop the old (request_id, category_id) unique constraint.
do $$
declare
  v_name text;
begin
  select conname into v_name
  from pg_constraint
  where conrelid = 'public.request_rooms'::regclass
    and contype = 'u'
    and pg_get_constraintdef(oid) like '%(request_id, category_id)%';
  if v_name is not null then
    execute format('alter table public.request_rooms drop constraint %I', v_name);
  end if;
end $$;

alter table public.request_rooms
  drop constraint if exists request_rooms_request_category_room_key;
alter table public.request_rooms
  add constraint request_rooms_request_category_room_key
  unique (request_id, category_id, room_key);

-- Measurements per room.
alter table public.request_field_values
  add column if not exists room_id uuid
    references public.request_rooms (id) on delete cascade;

comment on column public.request_field_values.room_id is
  'The unit (request_rooms row) these measurements belong to. Null = request-level.';

create index if not exists request_field_values_room_idx
  on public.request_field_values (room_id);

-- Replace the old (request_id, field_key) unique constraint with two partial
-- indexes: one per room, one for the request-level rows.
do $$
declare
  v_name text;
begin
  select conname into v_name
  from pg_constraint
  where conrelid = 'public.request_field_values'::regclass
    and contype = 'u'
    and pg_get_constraintdef(oid) like '%(request_id, field_key)%';
  if v_name is not null then
    execute format(
      'alter table public.request_field_values drop constraint %I', v_name);
  end if;
end $$;

create unique index if not exists request_field_values_room_field_uniq
  on public.request_field_values (request_id, room_id, field_key)
  where room_id is not null;

create unique index if not exists request_field_values_request_field_uniq
  on public.request_field_values (request_id, field_key)
  where room_id is null;

-- Checks to run before applying (read only, change nothing):
--   1) two rooms of one category sharing a key? must return zero rows.
--      select request_id, category_id, room_key, count(*)
--        from public.request_rooms group by 1, 2, 3 having count(*) > 1;
--   2) duplicate field keys inside one request?
--      select request_id, field_key, count(*)
--        from public.request_field_values group by 1, 2 having count(*) > 1;
