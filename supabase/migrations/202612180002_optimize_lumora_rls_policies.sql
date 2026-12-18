-- Optimize per-row RLS checks by evaluating auth.uid() once per statement.
-- Authorization predicates are unchanged; only the init-plan form is used.

drop policy if exists "agency owners read agency" on public.agencies;
create policy "agency owners read agency" on public.agencies
for select to authenticated
using (owner_id = (select auth.uid()) or private.is_lumora_admin());

drop policy if exists "applicant reads own applications" on public.agency_applications;
create policy "applicant reads own applications" on public.agency_applications
for select to authenticated
using (applicant_id = (select auth.uid()) or private.is_lumora_admin());

drop policy if exists "users create agency applications" on public.agency_applications;
create policy "users create agency applications" on public.agency_applications
for insert to authenticated
with check (
  applicant_id = (select auth.uid())
  and status = 'pending'
  and reviewed_by is null
  and reviewed_at is null
  and review_note is null
);

drop policy if exists "participants read own call history" on public.call_history;
create policy "participants read own call history" on public.call_history
for select to authenticated
using (caller_id = (select auth.uid()) or callee_id = (select auth.uid()));

drop policy if exists "authenticated create conversation" on public.conversations;
create policy "authenticated create conversation" on public.conversations
for insert to authenticated
with check (created_by = (select auth.uid()));

drop policy if exists "users manage own match preferences" on public.match_preferences;
create policy "users manage own match preferences" on public.match_preferences
for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

drop policy if exists "members send messages" on public.messages;
create policy "members send messages" on public.messages
for insert to authenticated
with check (
  sender_id = (select auth.uid())
  and exists (
    select 1 from public.conversation_members cm
    where cm.conversation_id = public.messages.conversation_id
      and cm.user_id = (select auth.uid())
  )
);

drop policy if exists "users update own profile" on public.profiles;
create policy "users update own profile" on public.profiles
for update to authenticated
using (id = (select auth.uid()))
with check (id = (select auth.uid()));

drop policy if exists "users manage own blocks" on public.user_blocks;
create policy "users manage own blocks" on public.user_blocks
for all to authenticated
using (blocker_id = (select auth.uid()))
with check (blocker_id = (select auth.uid()));

drop policy if exists "reporter or admin reads reports" on public.user_reports;
create policy "reporter or admin reads reports" on public.user_reports
for select to authenticated
using (reporter_id = (select auth.uid()) or private.is_lumora_admin());

drop policy if exists "users create own reports" on public.user_reports;
create policy "users create own reports" on public.user_reports
for insert to authenticated
with check (reporter_id = (select auth.uid()));

drop policy if exists "users read vip level" on public.user_vip_levels;
create policy "users read vip level" on public.user_vip_levels
for select to authenticated
using (user_id = (select auth.uid()));

drop policy if exists "users create own pending verification requests" on public.verification_requests;
create policy "users create own pending verification requests" on public.verification_requests
for insert to authenticated
with check (
  user_id = (select auth.uid())
  and method = 'selfie_liveness'
  and status = 'awaiting_liveness'
  and consent_version = '1'
);

drop policy if exists "users read own verification requests" on public.verification_requests;
create policy "users read own verification requests" on public.verification_requests
for select to authenticated
using (user_id = (select auth.uid()) or private.is_lumora_admin());

drop policy if exists "users read own ledger" on public.wallet_ledger;
create policy "users read own ledger" on public.wallet_ledger
for select to authenticated
using (user_id = (select auth.uid()));

drop policy if exists "users read own wallet" on public.wallets;
create policy "users read own wallet" on public.wallets
for select to authenticated
using (user_id = (select auth.uid()));

-- The ALL policy already includes SELECT; this separate SELECT policy is redundant.
drop policy if exists "admins read payroll" on public.agency_monthly_payroll;
