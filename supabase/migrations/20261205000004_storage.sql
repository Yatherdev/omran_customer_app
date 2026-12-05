-- Storage buckets + policies (architecture 4.6).
-- All buckets private; clients get short-lived signed URLs.
-- Path convention: {request_id}/{file} for request-media, etc.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('request-media', 'request-media', false, 15728640,
   array['image/jpeg', 'image/png', 'image/webp', 'image/heic']),
  ('stage-media', 'stage-media', false, 15728640,
   array['image/jpeg', 'image/png', 'image/webp']),
  ('contracts', 'contracts', false, 20971520,
   array['application/pdf', 'image/png', 'image/jpeg']),
  ('receipts', 'receipts', false, 10485760,
   array['application/pdf', 'image/png', 'image/jpeg']),
  ('quotes', 'quotes', false, 20971520, array['application/pdf']),
  ('catalog-private', 'catalog-private', false, 52428800, null),
  ('catalog-media', 'catalog-media', false, 5242880,
   array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

-- Helper: can the current user see this request? Mirrors the RLS rules in
-- 20261205000003_requests.sql so storage policies stay in one place.
create or replace function public.can_view_request(p_request_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.requests r
    where r.id = p_request_id
      and (
        r.customer_id = auth.uid()
        or (public.is_staff() and (
          public.has_role('owner')
          or public.has_role('management')
          or public.has_role('customer_service')
          or (public.has_role('expert') and r.assigned_expert_id = auth.uid())
          or (public.has_role('expert') and r.assigned_expert_id is null
              and r.status = 'submitted')
        ))
      )
  );
$$;

create or replace function public.owns_request(p_request_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.requests r
    where r.id = p_request_id and r.customer_id = auth.uid()
  );
$$;

-- request-media: path is {request_id}/{file}.
create policy request_media_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'request-media'
    and public.can_view_request(((storage.foldername(name))[1])::uuid)
  );

create policy request_media_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'request-media'
    and (
      public.owns_request(((storage.foldername(name))[1])::uuid)
      or (public.is_staff() and (
        public.has_role('expert') or public.has_role('management')
        or public.has_role('owner') or public.has_role('customer_service')
      ))
    )
  );

create policy request_media_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'request-media'
    and (
      public.owns_request(((storage.foldername(name))[1])::uuid)
      or public.is_staff()
    )
  );

-- catalog-media: approved swatch images. Any signed-in customer can read;
-- only staff can write.
create policy catalog_media_select on storage.objects
  for select to authenticated
  using (bucket_id = 'catalog-media');

create policy catalog_media_write on storage.objects
  for insert to authenticated
  with check (bucket_id = 'catalog-media' and public.is_staff());
create policy catalog_media_update on storage.objects
  for update to authenticated
  using (bucket_id = 'catalog-media' and public.is_staff());
create policy catalog_media_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'catalog-media' and public.is_staff());

-- catalog-private: raw catalog uploads, staff only.
create policy catalog_private_staff on storage.objects
  for all to authenticated
  using (bucket_id = 'catalog-private' and public.is_staff())
  with check (bucket_id = 'catalog-private' and public.is_staff());
