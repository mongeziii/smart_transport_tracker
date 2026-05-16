-- Tickets: card/cash payment + booking reference; remove QR column.
-- Safe to re-run: uses IF NOT EXISTS / IF EXISTS guards.

alter table public.tickets
  add column if not exists payment_method text default 'card';

alter table public.tickets
  add column if not exists booking_reference text;

-- Backfill reference for existing rows (first 8 hex chars of id, uppercased).
update public.tickets
set booking_reference = upper(substring(replace(id::text, '-', '') from 1 for 8))
where coalesce(trim(booking_reference), '') = '';

alter table public.tickets
  drop column if exists qr_code;

comment on column public.tickets.payment_method is 'card | cash';
comment on column public.tickets.booking_reference is 'Short display ref for driver (8 hex chars, uppercased)';
