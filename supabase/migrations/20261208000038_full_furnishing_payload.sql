-- Full-furnishing requests store the per-room draft as one jsonb payload.
-- request_rooms keeps one row per room for staff filtering; the payload keeps
-- the answers (dimensions, style, level, priorities, door swing) per room.
alter table public.requests
  add column if not exists full_furnishing jsonb;
