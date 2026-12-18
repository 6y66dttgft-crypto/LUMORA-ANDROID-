drop policy if exists "users create own pending verification requests" on public.verification_requests;
drop policy if exists "users create own verification requests" on public.verification_requests;
create policy "users create own verification requests" on public.verification_requests
for insert to authenticated
with check (
 user_id=(select auth.uid())
 and method in ('selfie_liveness','identity_photo')
 and status in ('awaiting_liveness','in_review')
 and consent_version='1'
 and evidence_path is not null
);
