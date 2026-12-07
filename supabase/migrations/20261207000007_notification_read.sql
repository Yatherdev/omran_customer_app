-- Customers may mark their own notifications read (read_at only).
create policy notifications_update_own on public.notifications
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- Guard: only read_at may change on customer updates.
create or replace function public.guard_notification_update()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null
     and public.is_staff() = false
     and (new.type is distinct from old.type
          or new.payload is distinct from old.payload
          or new.user_id is distinct from old.user_id) then
    raise exception 'notifications are read-only except read_at';
  end if;
  return new;
end;
$$;
drop trigger if exists trg_guard_notification on public.notifications;
create trigger trg_guard_notification
  before update on public.notifications
  for each row execute function public.guard_notification_update();
