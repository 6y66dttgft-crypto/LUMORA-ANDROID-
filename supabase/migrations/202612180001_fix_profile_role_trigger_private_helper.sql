-- Fix the profile role-protection trigger after migration 202612170004
-- moved is_lumora_admin() from the exposed public schema to private.
-- Without this replacement, ordinary profile updates can fail because the
-- old trigger body still resolves public.is_lumora_admin().
create or replace function public.prevent_lumora_role_escalation()
returns trigger
language plpgsql
set search_path = pg_catalog, public, private
as $$
begin
  if new.role is distinct from old.role and not private.is_lumora_admin() then
    raise exception 'Only a LUMORA administrator can change account roles';
  end if;
  return new;
end;
$$;

-- Keep this trigger-only function unavailable as a client RPC.
revoke all on function public.prevent_lumora_role_escalation() from public, anon, authenticated;
