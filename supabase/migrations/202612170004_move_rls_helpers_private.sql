-- Move internal RLS helper functions out of the exposed public API schema.
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

alter function public.is_lumora_admin() set schema private;
alter function public.is_lumora_conversation_member(uuid) set schema private;
alter function public.is_lumora_conversation_creator(uuid) set schema private;

revoke all on function private.is_lumora_admin() from public, anon;
revoke all on function private.is_lumora_conversation_member(uuid) from public, anon;
revoke all on function private.is_lumora_conversation_creator(uuid) from public, anon;

grant execute on function private.is_lumora_admin() to authenticated;
grant execute on function private.is_lumora_conversation_member(uuid) to authenticated;
grant execute on function private.is_lumora_conversation_creator(uuid) to authenticated;
