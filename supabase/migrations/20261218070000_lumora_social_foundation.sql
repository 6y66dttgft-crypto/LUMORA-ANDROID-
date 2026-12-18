-- LUMORA social foundation + initial administrator bootstrap.
-- Apply after the existing 20261218 migrations. Safe additive changes only.

-- Promote the explicitly supplied, verified account and keep role changes protected.
create or replace function public.prevent_lumora_role_escalation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_email text;
begin
  select lower(u.email) into v_email
  from auth.users as u
  where u.id = new.id;

  if v_email = '6y66dttgft@gmail.com' then
    new.role := 'admin';
    return new;
  end if;

  if tg_op = 'UPDATE'
     and new.role is distinct from old.role
     and not private.is_lumora_admin() then
    raise exception 'Only a LUMORA administrator can change account roles';
  end if;

  return new;
end;
$function$;

revoke all on function public.prevent_lumora_role_escalation() from public, anon, authenticated;

update public.profiles p
set role = 'admin', updated_at = now()
from auth.users u
where p.id = u.id
  and lower(u.email) = '6y66dttgft@gmail.com';

-- Matching: one directional like, mutual likes create a durable match.
create table if not exists public.user_likes (
  from_user_id uuid not null references auth.users(id) on delete cascade,
  to_user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (from_user_id, to_user_id),
  check (from_user_id <> to_user_id)
);
create index if not exists user_likes_to_user_idx on public.user_likes(to_user_id, created_at desc);

create table if not exists public.matches (
  id uuid primary key default gen_random_uuid(),
  user_low uuid not null references auth.users(id) on delete cascade,
  user_high uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  check (user_low < user_high),
  unique (user_low, user_high)
);

alter table public.user_likes enable row level security;
alter table public.matches enable row level security;
revoke all on public.user_likes, public.matches from anon;
grant select, insert, delete on public.user_likes to authenticated;
grant select on public.matches to authenticated;

drop policy if exists "users read likes involving them" on public.user_likes;
create policy "users read likes involving them" on public.user_likes
for select to authenticated
using (from_user_id = (select auth.uid()) or to_user_id = (select auth.uid()));

drop policy if exists "users send own likes" on public.user_likes;
create policy "users send own likes" on public.user_likes
for insert to authenticated
with check (from_user_id = (select auth.uid()) and to_user_id <> (select auth.uid()));

drop policy if exists "users remove own likes" on public.user_likes;
create policy "users remove own likes" on public.user_likes
for delete to authenticated
using (from_user_id = (select auth.uid()));

drop policy if exists "matched users read their matches" on public.matches;
create policy "matched users read their matches" on public.matches
for select to authenticated
using (user_low = (select auth.uid()) or user_high = (select auth.uid()));

create or replace function private.create_lumora_mutual_match()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_low uuid;
  v_high uuid;
begin
  if exists (
    select 1 from public.user_likes l
    where l.from_user_id = new.to_user_id
      and l.to_user_id = new.from_user_id
  ) then
    if new.from_user_id < new.to_user_id then
      v_low := new.from_user_id; v_high := new.to_user_id;
    else
      v_low := new.to_user_id; v_high := new.from_user_id;
    end if;
    insert into public.matches(user_low, user_high)
    values (v_low, v_high)
    on conflict (user_low, user_high) do nothing;
  end if;
  return new;
end;
$function$;
revoke all on function private.create_lumora_mutual_match() from public, anon, authenticated;
drop trigger if exists create_lumora_mutual_match_after_like on public.user_likes;
create trigger create_lumora_mutual_match_after_like
after insert on public.user_likes
for each row execute function private.create_lumora_mutual_match();

-- Social feed: text, image, or video posts. Media files live in the user's own storage folder.
create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references auth.users(id) on delete cascade,
  caption text not null default '' check (char_length(caption) <= 3000),
  media_path text,
  media_type text not null default 'text' check (media_type in ('text','image','video')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((media_type = 'text' and media_path is null) or (media_type in ('image','video') and media_path is not null)),
  check (char_length(caption) > 0 or media_path is not null)
);
create index if not exists posts_created_at_idx on public.posts(created_at desc);
create index if not exists posts_author_created_idx on public.posts(author_id, created_at desc);
alter table public.posts enable row level security;
revoke all on public.posts from anon;
grant select, insert, update, delete on public.posts to authenticated;

drop policy if exists "signed in users read feed posts" on public.posts;
create policy "signed in users read feed posts" on public.posts
for select to authenticated using (true);
drop policy if exists "users create own posts" on public.posts;
create policy "users create own posts" on public.posts
for insert to authenticated with check (author_id = (select auth.uid()));
drop policy if exists "authors or admins update posts" on public.posts;
create policy "authors or admins update posts" on public.posts
for update to authenticated
using (author_id = (select auth.uid()) or private.is_lumora_admin())
with check (author_id = (select auth.uid()) or private.is_lumora_admin());
drop policy if exists "authors or admins delete posts" on public.posts;
create policy "authors or admins delete posts" on public.posts
for delete to authenticated
using (author_id = (select auth.uid()) or private.is_lumora_admin());

-- Per-message deletion for everyone is only available to the original sender.
alter table public.messages
  add column if not exists deleted_for_all boolean not null default false,
  add column if not exists deleted_at timestamptz;
grant update (body, deleted_for_all, deleted_at) on public.messages to authenticated;
drop policy if exists "senders delete own messages for everyone" on public.messages;
create policy "senders delete own messages for everyone" on public.messages
for update to authenticated
using (sender_id = (select auth.uid()) and private.is_lumora_conversation_member(conversation_id))
with check (sender_id = (select auth.uid()) and private.is_lumora_conversation_member(conversation_id));

-- Public media bucket; writes are restricted to a folder named with the authenticated user id.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'lumora-media', 'lumora-media', true, 104857600,
  array['image/jpeg','image/png','image/webp','image/gif','video/mp4','video/quicktime','video/webm']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "lumora media owner uploads" on storage.objects;
create policy "lumora media owner uploads" on storage.objects
for insert to authenticated
with check (
  bucket_id = 'lumora-media'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);
drop policy if exists "lumora media owner updates" on storage.objects;
create policy "lumora media owner updates" on storage.objects
for update to authenticated
using (
  bucket_id = 'lumora-media'
  and (storage.foldername(name))[1] = (select auth.uid())::text
)
with check (
  bucket_id = 'lumora-media'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);
drop policy if exists "lumora media owner deletes" on storage.objects;
create policy "lumora media owner deletes" on storage.objects
for delete to authenticated
using (
  bucket_id = 'lumora-media'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

comment on table public.posts is 'Authenticated social feed posts. Media is stored in the lumora-media bucket.';
comment on table public.matches is 'Created server-side only after two users like each other.';
