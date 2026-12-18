-- LUMORA foreign-key indexes identified by the Supabase performance advisor.
-- Safe to apply after 202612180002_optimize_lumora_rls_policies.sql.
-- No data is changed; indexes improve joins and referential-action checks.

create index if not exists agencies_owner_id_idx
  on public.agencies (owner_id);

create index if not exists agency_applications_applicant_id_idx
  on public.agency_applications (applicant_id);

create index if not exists agency_applications_reviewed_by_idx
  on public.agency_applications (reviewed_by);

create index if not exists agency_monthly_payroll_agency_id_idx
  on public.agency_monthly_payroll (agency_id);

create index if not exists agency_monthly_payroll_approved_by_idx
  on public.agency_monthly_payroll (approved_by);

create index if not exists conversation_members_user_id_idx
  on public.conversation_members (user_id);

create index if not exists conversations_created_by_idx
  on public.conversations (created_by);

create index if not exists messages_sender_id_idx
  on public.messages (sender_id);

create index if not exists user_blocks_blocked_id_idx
  on public.user_blocks (blocked_id);

create index if not exists user_reports_message_id_idx
  on public.user_reports (message_id);

create index if not exists user_reports_reported_user_id_idx
  on public.user_reports (reported_user_id);

create index if not exists user_reports_reporter_id_idx
  on public.user_reports (reporter_id);

create index if not exists verification_requests_reviewed_by_idx
  on public.verification_requests (reviewed_by);

create index if not exists wallet_ledger_user_id_idx
  on public.wallet_ledger (user_id);
