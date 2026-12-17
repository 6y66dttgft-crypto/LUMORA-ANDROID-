-- LUMORA security hardening migration
-- Apply after 202612170001_lumora_core.sql.
-- This migration is safe to re-run.

-- Fix the message membership check: explicitly reference the outer messages row.
drop policy if exists "members send messages" on public.messages;
create policy "members send messages" on public.messages
for insert to authenticated
with check (
  sender_id = auth.uid()
  and exists (
    select 1
    from public.conversation_members cm
    where cm.conversation_id = public.messages.conversation_id
      and cm.user_id = auth.uid()
  )
);

-- Clients must use the SECURITY DEFINER RPC to create direct conversations.
-- This prevents clients from inserting arbitrary conversations/memberships directly.
revoke insert, update, delete on public.conversations from anon, authenticated;
revoke insert, update, delete on public.conversation_members from anon, authenticated;

-- Keep helper functions callable by signed-in users because RLS policies use them.
-- Do not expose them to anonymous sessions.
revoke all on function public.is_lumora_admin() from public, anon;
grant execute on function public.is_lumora_admin() to authenticated;

revoke all on function public.is_lumora_conversation_member(uuid) from public, anon;
grant execute on function public.is_lumora_conversation_member(uuid) to authenticated;

revoke all on function public.is_lumora_conversation_creator(uuid) from public, anon;
grant execute on function public.is_lumora_conversation_creator(uuid) to authenticated;

-- The direct-conversation RPC is the only client entry point for conversation creation.
revoke all on function public.create_lumora_direct_conversation(uuid) from public, anon;
grant execute on function public.create_lumora_direct_conversation(uuid) to authenticated;

-- Applicants may submit pending requests, but cannot pre-fill administrative review fields.
drop policy if exists "users create agency applications" on public.agency_applications;
create policy "users create agency applications" on public.agency_applications
for insert to authenticated
with check (
  applicant_id = auth.uid()
  and status = 'pending'
  and reviewed_by is null
  and reviewed_at is null
  and review_note is null
);

-- Ensure profile timestamps are maintained by the database.
create or replace function public.set_lumora_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists set_lumora_profiles_updated_at on public.profiles;
create trigger set_lumora_profiles_updated_at
before update on public.profiles
for each row execute procedure public.set_lumora_updated_at();

drop trigger if exists set_lumora_wallets_updated_at on public.wallets;
create trigger set_lumora_wallets_updated_at
before update on public.wallets
for each row execute procedure public.set_lumora_updated_at();

-- Do not allow anonymous execution of trigger-only functions.
revoke all on function public.handle_new_lumora_user() from public, anon, authenticated;
revoke all on function public.create_lumora_wallet() from public, anon, authenticated;
revoke all on function public.prevent_lumora_role_escalation() from public, anon, authenticated;
revoke all on function public.set_lumora_updated_at() from public, anon, authenticated;
