-- LUMORA initial backend schema
-- Apply this file once in Supabase SQL Editor. Never expose the service_role key in the app.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'عضو لومورا',
  username text unique,
  country_code text,
  bio text not null default '',
  avatar_url text,
  role text not null default 'user' check (role in ('user','admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.is_lumora_admin()
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists(select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

create or replace function public.prevent_lumora_role_escalation()
returns trigger language plpgsql
set search_path = public
as $$
begin
  if new.role is distinct from old.role and not public.is_lumora_admin() then
    raise exception 'Only a LUMORA administrator can change account roles';
  end if;
  return new;
end;
$$;

drop trigger if exists protect_lumora_profile_role on public.profiles;
create trigger protect_lumora_profile_role
before update on public.profiles
for each row execute procedure public.prevent_lumora_role_escalation();

create or replace function public.handle_new_lumora_user()
returns trigger language plpgsql security definer
set search_path = public
as $$
begin
  insert into public.profiles(id, display_name)
  values (new.id, coalesce(nullif(new.raw_user_meta_data->>'display_name',''), 'عضو لومورا'))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_lumora_auth_user_created on auth.users;
create trigger on_lumora_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_lumora_user();

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  kind text not null default 'direct' check (kind in ('direct','group')),
  title text,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.conversation_members (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (conversation_id, user_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references auth.users(id),
  body text not null check (char_length(body) between 1 and 5000),
  created_at timestamptz not null default now(),
  edited_at timestamptz
);

create index if not exists messages_conversation_created_idx
on public.messages(conversation_id, created_at desc);

create table if not exists public.user_blocks (
  blocker_id uuid not null references auth.users(id) on delete cascade,
  blocked_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

create table if not exists public.user_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references auth.users(id),
  reported_user_id uuid references auth.users(id),
  message_id uuid references public.messages(id) on delete set null,
  reason text not null check (char_length(reason) between 3 and 1000),
  status text not null default 'open' check (status in ('open','reviewing','resolved','dismissed')),
  created_at timestamptz not null default now()
);

create table if not exists public.agency_applications (
  id uuid primary key default gen_random_uuid(),
  applicant_id uuid not null references auth.users(id),
  agency_name text not null check (char_length(agency_name) between 2 and 80),
  country_code text not null,
  details text not null default '',
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  reviewed_by uuid references auth.users(id),
  reviewed_at timestamptz,
  review_note text,
  created_at timestamptz not null default now()
);

create table if not exists public.agencies (
  id uuid primary key default gen_random_uuid(),
  application_id uuid unique not null references public.agency_applications(id),
  name text not null,
  country_code text not null,
  owner_id uuid not null references auth.users(id),
  status text not null default 'active' check (status in ('active','suspended')),
  created_at timestamptz not null default now()
);

create table if not exists public.wallets (
  user_id uuid primary key references auth.users(id) on delete cascade,
  balance_coins bigint not null default 0 check (balance_coins >= 0),
  updated_at timestamptz not null default now()
);

create table if not exists public.wallet_ledger (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id),
  amount_coins bigint not null check (amount_coins <> 0),
  entry_type text not null check (entry_type in ('topup','gift_sent','gift_received','refund','admin_adjustment','payout')),
  reference_id uuid,
  description text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.agency_monthly_payroll (
  id uuid primary key default gen_random_uuid(),
  agency_id uuid not null references public.agencies(id),
  period_start date not null,
  period_end date not null,
  amount_minor_units bigint not null check (amount_minor_units >= 0),
  currency_code text not null default 'USD',
  status text not null default 'draft' check (status in ('draft','approved','paid','cancelled')),
  approved_by uuid references auth.users(id),
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  check (period_end >= period_start)
);

create table if not exists public.match_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  preferred_country text,
  preferred_language text,
  updated_at timestamptz not null default now()
);

-- Security-definer helpers avoid recursive row-level-security checks on membership.
create or replace function public.is_lumora_conversation_member(p_conversation_id uuid)
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists(
    select 1 from public.conversation_members
    where conversation_id = p_conversation_id and user_id = auth.uid()
  );
$$;

create or replace function public.is_lumora_conversation_creator(p_conversation_id uuid)
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists(
    select 1 from public.conversations
    where id = p_conversation_id and created_by = auth.uid()
  );
$$;

create or replace function public.create_lumora_direct_conversation(p_other_user uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_me uuid := auth.uid();
  v_conversation uuid;
begin
  if v_me is null then raise exception 'Authentication required'; end if;
  if p_other_user is null or p_other_user = v_me then raise exception 'Choose another user'; end if;
  if not exists(select 1 from public.profiles where id = p_other_user) then raise exception 'User not found'; end if;
  if exists(
    select 1 from public.user_blocks
    where (blocker_id = v_me and blocked_id = p_other_user)
       or (blocker_id = p_other_user and blocked_id = v_me)
  ) then raise exception 'Messaging is unavailable for this user'; end if;

  select c.id into v_conversation
  from public.conversations c
  join public.conversation_members cm on cm.conversation_id = c.id
  where c.kind = 'direct'
  group by c.id
  having count(*) = 2
     and count(*) filter (where cm.user_id in (v_me, p_other_user)) = 2
  limit 1;

  if v_conversation is null then
    insert into public.conversations(kind, created_by)
    values ('direct', v_me)
    returning id into v_conversation;
    insert into public.conversation_members(conversation_id, user_id)
    values (v_conversation, v_me), (v_conversation, p_other_user);
  end if;
  return v_conversation;
end;
$$;

grant execute on function public.create_lumora_direct_conversation(uuid) to authenticated;

-- Provision a zero-balance wallet for every newly created profile.
create or replace function public.create_lumora_wallet()
returns trigger language plpgsql security definer
set search_path = public
as $$
begin
  insert into public.wallets(user_id) values (new.id) on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_lumora_profile_created on public.profiles;
create trigger on_lumora_profile_created
after insert on public.profiles
for each row execute procedure public.create_lumora_wallet();

alter table public.profiles enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;
alter table public.user_blocks enable row level security;
alter table public.user_reports enable row level security;
alter table public.agency_applications enable row level security;
alter table public.agencies enable row level security;
alter table public.wallets enable row level security;
alter table public.wallet_ledger enable row level security;
alter table public.agency_monthly_payroll enable row level security;
alter table public.match_preferences enable row level security;

create policy "profiles readable by signed in users" on public.profiles
for select to authenticated using (true);
create policy "users update own profile" on public.profiles
for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

create policy "members read conversations" on public.conversations
for select to authenticated using (
  public.is_lumora_conversation_member(id)
);
create policy "authenticated create conversation" on public.conversations
for insert to authenticated with check (created_by = auth.uid());
create policy "members read membership" on public.conversation_members
for select to authenticated using (
  public.is_lumora_conversation_member(conversation_id)
);
create policy "creator add conversation members" on public.conversation_members
for insert to authenticated with check (
  public.is_lumora_conversation_creator(conversation_id)
);
create policy "members read messages" on public.messages
for select to authenticated using (
  public.is_lumora_conversation_member(conversation_id)
);
create policy "members send messages" on public.messages
for insert to authenticated with check (
  sender_id = auth.uid()
  and exists(select 1 from public.conversation_members cm where cm.conversation_id = conversation_id and cm.user_id = auth.uid())
);

create policy "users manage own blocks" on public.user_blocks
for all to authenticated using (blocker_id = auth.uid()) with check (blocker_id = auth.uid());
create policy "users create own reports" on public.user_reports
for insert to authenticated with check (reporter_id = auth.uid());
create policy "reporter or admin reads reports" on public.user_reports
for select to authenticated using (reporter_id = auth.uid() or public.is_lumora_admin());
create policy "admin reviews reports" on public.user_reports
for update to authenticated using (public.is_lumora_admin()) with check (public.is_lumora_admin());

create policy "users create agency applications" on public.agency_applications
for insert to authenticated with check (applicant_id = auth.uid() and status = 'pending');
create policy "applicant reads own applications" on public.agency_applications
for select to authenticated using (applicant_id = auth.uid() or public.is_lumora_admin());
create policy "admin reviews agency applications" on public.agency_applications
for update to authenticated using (public.is_lumora_admin()) with check (public.is_lumora_admin());

create policy "agency owners read agency" on public.agencies
for select to authenticated using (owner_id = auth.uid() or public.is_lumora_admin());
create policy "admins create agencies after approval" on public.agencies
for insert to authenticated with check (public.is_lumora_admin());

create policy "users read own wallet" on public.wallets
for select to authenticated using (user_id = auth.uid());
create policy "users read own ledger" on public.wallet_ledger
for select to authenticated using (user_id = auth.uid());
create policy "admins read payroll" on public.agency_monthly_payroll
for select to authenticated using (public.is_lumora_admin());
create policy "admins manage payroll" on public.agency_monthly_payroll
for all to authenticated using (public.is_lumora_admin()) with check (public.is_lumora_admin());

create policy "users manage own match preferences" on public.match_preferences
for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- No client-side wallet balance or ledger writes are allowed.
revoke insert, update, delete on public.wallets from anon, authenticated;
revoke insert, update, delete on public.wallet_ledger from anon, authenticated;

-- Enable Supabase Realtime for the chat message stream when the default publication exists.
do $lumora$
begin
  if exists(select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists(
       select 1 from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public'
         and tablename = 'messages'
     ) then
    execute 'alter publication supabase_realtime add table public.messages';
  end if;
end;
$lumora$;
