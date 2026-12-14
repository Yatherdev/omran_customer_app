-- Multi-room orders: one request, an ordered list of rooms inside it.
alter table public.requests
  add column if not exists rooms jsonb not null default '[]'::jsonb;

-- Which room a reference photo belongs to. 0 keeps every existing photo working.
alter table public.request_photos
  add column if not exists room_index int not null default 0;

comment on column public.requests.rooms is
  'Ordered rooms of a full-furnishing order: [{category_id, name_ar, notes, fields, needs, photo_ids}]';
