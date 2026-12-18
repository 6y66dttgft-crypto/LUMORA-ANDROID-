-- Private identity evidence upload for manual LUMORA review.
alter table public.verification_requests
  add column if not exists evidence_path text;

alter table public.verification_requests
  drop constraint if exists verification_requests_method_check;
alter table public.verification_requests
  add constraint verification_requests_method_check
  check (method in ('selfie_liveness','identity_photo'));

grant insert (evidence_path) on public.verification_requests to authenticated;

insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('lumora-verification','lumora-verification',false,15728640,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update
set public=false,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;

drop policy if exists "lumora verification owner uploads" on storage.objects;
create policy "lumora verification owner uploads" on storage.objects
for insert to authenticated
with check (bucket_id='lumora-verification' and (storage.foldername(name))[1]=(select auth.uid())::text);

drop policy if exists "lumora verification owner or admin reads" on storage.objects;
create policy "lumora verification owner or admin reads" on storage.objects
for select to authenticated
using (
 bucket_id='lumora-verification'
 and (
  (storage.foldername(name))[1]=(select auth.uid())::text
  or private.is_lumora_admin()
 )
);

drop policy if exists "lumora verification owner or admin deletes" on storage.objects;
create policy "lumora verification owner or admin deletes" on storage.objects
for delete to authenticated
using (
 bucket_id='lumora-verification'
 and (
  (storage.foldername(name))[1]=(select auth.uid())::text
  or private.is_lumora_admin()
 )
);
comment on column public.verification_requests.evidence_path is 'Private path to a user-submitted identity or profile photo for manual review; never public.';
