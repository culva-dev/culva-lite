-- history_deletion schema v8 (2026-12-06): fast tenant purge.
--
-- The v6 body deleted millions of rows while three per-row AFTER triggers
-- (scope counter, read projection, lexical projection) and eleven secondary
-- indexes were live. A 2.49M-row tenant ran 15h at ~3-7 rows/s and was
-- cancelled at ~10% completion. The fast body:
--   * disables the user triggers and drops the secondary indexes for the
--     duration (DDL is transactional, so a failure restores both),
--   * deletes the two projection tables explicitly before the base table,
--   * rebuilds the indexes, re-enables the triggers, ANALYZEs and clears the
--     scope counter row before returning.
-- Same signature and return shape, so callers are unchanged.

CREATE OR REPLACE FUNCTION public.culva_purge_tenant_history(p_tenant_id text, p_max_account_epoch bigint, p_max_namespace_generation bigint, p_overview_clear_epoch bigint)
 RETURNS TABLE(deleted_sources bigint, deleted_candidates bigint, deleted_jobs bigint, deleted_dead_letters bigint, deleted_outbox bigint, deleted_derived_lineage bigint, deleted_vector_cleanup_tasks bigint, deleted_observations bigint, deleted_consolidation_scopes bigint, deleted_provider_attempts bigint, deleted_recovery_receipts bigint, deleted_consolidation_vector_outbox bigint, deleted_skip_receipts bigint)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_active bigint;
begin
  if coalesce(length(p_tenant_id), 0) = 0 or p_max_account_epoch < 1
     or p_max_namespace_generation < 1 or p_overview_clear_epoch < 1 then
    raise exception 'invalid bounded tenant history purge' using errcode = '22023';
  end if;
  -- Use a session-level lock so it can be released before the large deletes.
  perform pg_advisory_lock(hashtextextended(p_tenant_id, 0));
  perform 1 from saas_extraction_jobs
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation
   for update;
  perform 1 from saas_vector_cleanup_tasks
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation
   for update;
  perform 1 from saas_consolidation_scopes
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation
   for update;
  select count(*) into v_active from saas_extraction_jobs
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation and state = 'extracting'
     and leased_until > extract(epoch from now())::bigint;
  if v_active > 0 then
    raise exception 'extraction leases are still active' using errcode = '55000';
  end if;
  select count(*) into v_active from saas_vector_cleanup_tasks
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation and state = 'extracting'
     and leased_until > extract(epoch from now())::bigint;
  if v_active > 0 then
    raise exception 'vector cleanup leases are still active' using errcode = '55000';
  end if;
  select count(*) into v_active from saas_consolidation_scopes
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation and state = 'running'
     and leased_until > extract(epoch from now())::bigint;
  if v_active > 0 then
    raise exception 'consolidation leases are still active' using errcode = '55000';
  end if;
  -- Row locks acquired above continue fencing lease acquisition until commit.
  -- Release only the advisory lock before the large delete sequence so
  -- unrelated tenant discovery/purge operations do not convoy behind it.
  perform pg_advisory_unlock(hashtextextended(p_tenant_id, 0));
  -- Fast path: the three per-row AFTER triggers and the secondary indexes
  -- dominate a multi-million row tenant. DDL is transactional, so any
  -- failure restores both with the rollback.
  set local maintenance_work_mem = '1GB';
  set local max_parallel_maintenance_workers = 2;
  alter table saas_candidates disable trigger user;
  drop index if exists saas_candidates_search_idx;
  drop index if exists saas_candidates_core_record_value_trgm_idx;
  drop index if exists saas_candidates_consolidated_seq_idx;
  drop index if exists saas_candidates_observation_lookup_idx;
  drop index if exists saas_candidates_readiness_idx;
  drop index if exists saas_candidates_ready_count_idx;
  drop index if exists idx_saas_candidates_source;
  drop index if exists idx_saas_candidates_user_partition;
  drop index if exists saas_candidates_ready_source_scope_idx;
  drop index if exists saas_candidates_partition_readiness_idx;
  drop index if exists idx_saas_candidates_retention_sweep;

  select count(*) into deleted_dead_letters from saas_extraction_jobs
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation and state = 'dead_letter';
  delete from saas_consolidation_vector_outbox
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  get diagnostics deleted_consolidation_vector_outbox = row_count;
  delete from saas_consolidation_provider_attempts
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  get diagnostics deleted_provider_attempts = row_count;
  delete from saas_consolidation_recovery_receipts
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  get diagnostics deleted_recovery_receipts = row_count;
  delete from saas_consolidation_skip_receipts
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  get diagnostics deleted_skip_receipts = row_count;
  delete from saas_observations
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  get diagnostics deleted_observations = row_count;
  delete from saas_consolidation_scopes
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  get diagnostics deleted_consolidation_scopes = row_count;
  delete from saas_vector_cleanup_tasks
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  get diagnostics deleted_vector_cleanup_tasks = row_count;
  delete from saas_candidate_read_projection
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  delete from saas_candidate_lexical_projection
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  delete from saas_candidates
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  get diagnostics deleted_candidates = row_count;
  CREATE INDEX saas_candidates_search_idx ON public.saas_candidates USING gin (to_tsvector('simple'::regconfig, ((((COALESCE((payload #>> '{core_record,topic_id}'::text[]), ''::text) || ' '::text) || COALESCE((payload #>> '{core_record,key}'::text[]), ''::text)) || ' '::text) || COALESCE((payload #>> '{core_record,value}'::text[]), ''::text))));
  CREATE INDEX saas_candidates_core_record_value_trgm_idx ON public.saas_candidates USING gin (COALESCE((payload #>> '{core_record,value}'::text[]), ''::text) gin_trgm_ops);
  CREATE INDEX saas_candidates_consolidated_seq_idx ON public.saas_candidates USING btree (tenant_id, namespace_id, account_epoch, namespace_generation, consolidated_seq);
  CREATE INDEX saas_candidates_observation_lookup_idx ON public.saas_candidates USING btree (tenant_id, namespace_id, account_epoch, namespace_generation, candidate_id) WHERE (((payload ->> 'derived_kind'::text) = 'observation'::text) AND ((payload ->> 'state'::text) = 'candidate_ready_for_gate'::text) AND (COALESCE((payload ->> 'tombstone_state'::text), 'active'::text) = 'active'::text));
  CREATE INDEX saas_candidates_readiness_idx ON public.saas_candidates USING btree (tenant_id, namespace_id, account_epoch, namespace_generation, ((payload ->> 'state'::text)), COALESCE((payload ->> 'tombstone_state'::text), 'active'::text), ((payload ->> 'source_id'::text)));
  CREATE INDEX saas_candidates_ready_count_idx ON public.saas_candidates USING btree (tenant_id, namespace_id, account_epoch, namespace_generation) WHERE (((payload ->> 'state'::text) = 'candidate_ready_for_gate'::text) AND (COALESCE((payload ->> 'tombstone_state'::text), 'active'::text) = 'active'::text));
  CREATE INDEX idx_saas_candidates_source ON public.saas_candidates USING btree (tenant_id, namespace_id, account_epoch, namespace_generation, ((payload ->> 'source_id'::text)));
  CREATE INDEX idx_saas_candidates_user_partition ON public.saas_candidates USING btree (tenant_id, namespace_id, account_epoch, namespace_generation, COALESCE((payload ->> 'user_partition'::text), ''::text));
  CREATE INDEX saas_candidates_ready_source_scope_idx ON public.saas_candidates USING btree (tenant_id, namespace_id, account_epoch, namespace_generation, candidate_source_id, candidate_state, candidate_tombstone_state);
  CREATE INDEX saas_candidates_partition_readiness_idx ON public.saas_candidates USING btree (tenant_id, namespace_id, account_epoch, namespace_generation, COALESCE((payload ->> 'user_partition'::text), ''::text), ((payload ->> 'state'::text)), COALESCE((payload ->> 'tombstone_state'::text), 'active'::text), ((payload ->> 'source_id'::text)));
  CREATE INDEX idx_saas_candidates_retention_sweep ON public.saas_candidates USING btree (tenant_id, namespace_id, account_epoch, namespace_generation, candidate_source_id text_pattern_ops) WHERE (candidate_tombstone_state = 'active'::text);
  alter table saas_candidates enable trigger user;
  analyze saas_candidates;
  delete from saas_scope_counters
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;

  delete from saas_sources
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  get diagnostics deleted_sources = row_count;
  delete from saas_extraction_jobs
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  get diagnostics deleted_jobs = row_count;
  delete from saas_job_outbox
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  get diagnostics deleted_outbox = row_count;
  delete from saas_derived_lineage
   where tenant_id = p_tenant_id and account_epoch <= p_max_account_epoch
     and namespace_generation <= p_max_namespace_generation;
  get diagnostics deleted_derived_lineage = row_count;
  return next;
exception when others then
  perform pg_advisory_unlock(hashtextextended(p_tenant_id, 0));
  raise;
end;
$function$


revoke all on function culva_purge_tenant_history(text,bigint,bigint,bigint) from public;
grant execute on function culva_purge_tenant_history(text,bigint,bigint,bigint) to culva_api;

insert into culva_schema_versions(component, version, applied_at)
values ('history_deletion', 8, now())
on conflict (component) do update set
  version = greatest(culva_schema_versions.version, excluded.version),
  applied_at = now();
