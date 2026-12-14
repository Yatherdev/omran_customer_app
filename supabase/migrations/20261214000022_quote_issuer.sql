-- The quote document needs the name of the employee who wrote it. The quote
-- snapshot (get_quote) has no issuer, and a customer cannot read another
-- profile row, so this small function returns just the name, only for a quote
-- the caller is allowed to see.

create or replace function public.get_quote_issuer(p_version_id uuid)
returns text
language sql
stable
security definer
set search_path = public
as $$
  select p.full_name
  from public.quote_versions v
  join public.quotes q on q.id = v.quote_id
  join public.profiles p on p.id = q.created_by
  where v.id = p_version_id
    and public.can_view_request(q.request_id);
$$;

revoke all on function public.get_quote_issuer(uuid) from public, anon;
grant execute on function public.get_quote_issuer(uuid) to authenticated;
