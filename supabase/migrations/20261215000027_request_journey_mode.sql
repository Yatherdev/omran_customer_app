-- وضع الرحلة (قطعة واحدة / فرش كامل) بيتخزن على الطلب نفسه.
-- nullable من غير default: الطلبات القديمة تفضل NULL (مجهولة) —
-- مفيش تخمين ومفيش تعبئة تلقائية.
alter table public.requests
  add column if not exists journey_mode text
  check (journey_mode in ('single', 'full'));

comment on column public.requests.journey_mode is
  'single = رحلة القطعة الواحدة، full = فرش أثاث كامل. NULL = طلب قديم من غير وضع محفوظ.';
