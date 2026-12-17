-- LUMORA phase 1: private verification request metadata only.
-- No selfie, face template, biometric vector, or identity document is stored here.
create table if not exists public.verification_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  method text not null default 'selfie_liveness' check (method = 'selfie_liveness'),
  status text not null default 'awaiting_liveness'
    check (status in ('awaiting_liveness','in_review','verified','rejected','expired')),
  consent_version text not null,
  provider text,
  provider_reference text,
  review_note text,
  reviewed_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists verification_requests_user_created_idx
  on public.verification_requests(user_id, created_at desc);
create unique index if not exists verification_requests_one_open_per_user_idx
  on public.verification_requests(user_id)
  where status in ('awaiting_liveness','in_review');
alter table public.verification_requests enable row level security;
revoke all on public.verification_requests from anon;
revoke insert, update, delete on public.verification_requests from authenticated;
grant select on public.verification_requests to authenticated;
grant insert (user_id, method, status, consent_version) on public.verification_requests to authenticated;
drop policy if exists "users read own verification requests" on public.verification_requests;
create policy "users read own verification requests"
  on public.verification_requests for select to authenticated
  using (user_id = auth.uid() or private.is_lumora_admin());
drop policy if exists "users create own pending verification requests" on public.verification_requests;
create policy "users create own pending verification requests"
  on public.verification_requests for insert to authenticated
  with check (user_id = auth.uid() and method = 'selfie_liveness'
    and status = 'awaiting_liveness' and consent_version = '1');
drop policy if exists "admins review verification requests" on public.verification_requests;
create policy "admins review verification requests"
  on public.verification_requests for update to authenticated
  using (private.is_lumora_admin()) with check (private.is_lumora_admin());
comment on table public.verification_requests is
  'Stores verification workflow metadata only. Never store raw selfies or biometric templates here.';
