-- consolidation schema v7 (2026-12-09): the worker role may trim the derived
-- outbox too.
--
-- v5 introduced culva_trim_consolidation_outbox_derived as SECURITY DEFINER
-- and granted EXECUTE to culva_api only. The same trim runs from the worker
-- whenever a retire/purge cascade reaches a source that derived lineage cites
-- (ExtractionWorkflow retirement), and the worker connects as
-- culva_recall_worker. There every such job died with InsufficientPrivilege
-- and was dead-lettered after its retries, so ingestion silently stopped
-- landing. SECURITY DEFINER covers the table rights; the caller still needs
-- EXECUTE.

grant execute on function culva_trim_consolidation_outbox_derived(text,text,bigint,bigint,jsonb)
  to culva_recall_worker;

insert into culva_schema_versions(component, version, applied_at)
values ('consolidation', 7, now())
on conflict (component) do update set
  version = greatest(culva_schema_versions.version, excluded.version),
  applied_at = now();
