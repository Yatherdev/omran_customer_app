-- Add 'rejected' to request_status: the expert can send a request back
-- when reference photos are unclear or measurements are missing.
-- Kept alone in this file: ALTER TYPE ... ADD VALUE cannot be used in
-- the same transaction that references the new value.
alter type public.request_status add value 'rejected';
