-- LUMORA phase 2: chat cleanup RPC, call history, and VIP levels.
-- Chat cleanup removes only the current user's memberships; it never deletes other users' messages.

create or replace function public.hide_all_my_conversations()
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_user uuid := auth.uid();
  v_count integer;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  delete from public.conversation_members where user_id = v_user;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;
revoke all on function public.hide_all_my_conversations() from public, anon;
grant execute on function public.hide_all_my_conversations() to authenticated;

create table if not exists public.call_history (
  id uuid primary key default gen_random_uuid(),
  caller_id uuid not null references auth.users(id) on delete cascade,
  callee_id uuid not null references auth.users(id) on delete cascade,
  call_type text not null check (call_type in ('audio','video')),
  status text not null check (status in ('completed','missed','rejected','cancelled')),
  started_at timestamptz not null default now(),
  duration_seconds integer not null default 0 check (duration_seconds >= 0),
  created_at timestamptz not null default now(),
  check (caller_id <> callee_id)
);
create index if not exists call_history_caller_created_idx on public.call_history(caller_id, created_at desc);
create index if not exists call_history_callee_created_idx on public.call_history(callee_id, created_at desc);
alter table public.call_history enable row level security;
revoke all on public.call_history from anon, authenticated;
grant select on public.call_history to authenticated;
drop policy if exists "participants read own call history" on public.call_history;
create policy "participants read own call history"
  on public.call_history for select to authenticated
  using (caller_id = auth.uid() or callee_id = auth.uid());
comment on table public.call_history is
  'Call metadata only. Call service writes records server-side; participants can read only their own call history.';

create table if not exists public.user_vip_levels (
  user_id uuid primary key references auth.users(id) on delete cascade,
  level integer not null default 0 check (level between 0 and 20),
  is_infinite boolean not null default false,
  experience_points bigint not null default 0 check (experience_points >= 0),
  updated_at timestamptz not null default now(),
  check (not is_infinite or level = 20)
);
alter table public.user_vip_levels enable row level security;
revoke all on public.user_vip_levels from anon, authenticated;
grant select on public.user_vip_levels to authenticated;
drop policy if exists "users read vip level" on public.user_vip_levels;
create policy "users read vip level"
  on public.user_vip_levels for select to authenticated
  using (user_id = auth.uid());
comment on table public.user_vip_levels is
  'VIP progression managed only by trusted server/admin processes; clients have read-only access.';
