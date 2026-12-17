-- LUMORA: prevent clients from invoking the RLS auto-enable event trigger.
-- Event triggers are managed by the database; this function is not an app RPC.
revoke all on function public.rls_auto_enable() from public, anon, authenticated;
