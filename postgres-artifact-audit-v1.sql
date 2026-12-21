-- Under tenant RLS the API can seek by object_ref before checking JSON keys.
-- Exclude recall traffic and allow writes during an upgrade of a large log.
create index concurrently if not exists idx_audit_artifact_key
  on public.audit_events (tenant_id, object_ref, event_id desc)
  where event_type = 'ingest';

-- An interrupted concurrent build leaves a named but invalid index.
do $$
begin
  if not exists (
    select 1 from pg_index
    where indexrelid = 'public.idx_audit_artifact_key'::regclass
      and indrelid = 'public.audit_events'::regclass and indisvalid
  ) then
    raise exception 'Invalid idx_audit_artifact_key. Reindex concurrently before retrying migration.';
  end if;
end $$;

insert into public.culva_schema_versions(component, version, applied_at)
values ('artifact_audit', 1, now())
on conflict (component) do update set
  version = greatest(culva_schema_versions.version, excluded.version), applied_at = now();
