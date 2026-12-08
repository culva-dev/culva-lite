#!/usr/bin/env bash
set -euo pipefail

: "${POSTGRES_DB:?POSTGRES_DB is required}"
: "${CULVA_API_DB_PASSWORD:?CULVA_API_DB_PASSWORD is required}"
: "${CULVA_WORKER_DB_PASSWORD:?CULVA_WORKER_DB_PASSWORD is required}"
: "${CULVA_CONTROL_DB_PASSWORD:?CULVA_CONTROL_DB_PASSWORD is required}"

psql --set=ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  --set=api_password="$CULVA_API_DB_PASSWORD" \
  --set=worker_password="$CULVA_WORKER_DB_PASSWORD" \
  --set=control_password="$CULVA_CONTROL_DB_PASSWORD" \
  --set=db_name="$POSTGRES_DB" <<'SQL'
select format(
  'create role culva_api login password %L nosuperuser nobypassrls',
  :'api_password'
) where not exists (select 1 from pg_roles where rolname = 'culva_api') \gexec
select format('alter role culva_api login password %L nosuperuser nobypassrls', :'api_password') \gexec

select format(
  'create role culva_recall_worker login password %L nosuperuser nobypassrls',
  :'worker_password'
) where not exists (select 1 from pg_roles where rolname = 'culva_recall_worker') \gexec
select format(
  'alter role culva_recall_worker login password %L nosuperuser nobypassrls',
  :'worker_password'
) \gexec

select format(
  'create role culva_control login password %L nosuperuser nobypassrls',
  :'control_password'
) where not exists (select 1 from pg_roles where rolname = 'culva_control') \gexec
select format(
  'alter role culva_control login password %L nosuperuser nobypassrls',
  :'control_password'
) \gexec

grant connect on database :"db_name" to culva_api, culva_recall_worker, culva_control;
grant usage on schema public to culva_api, culva_recall_worker, culva_control;
grant select on culva_schema_versions, saas_memory_fences to culva_api, culva_recall_worker;
grant select, insert, update, delete on
  placement_events, placement_current, audit_events,
  saas_sources, saas_candidates, saas_extraction_jobs, saas_job_outbox,
  saas_purge_records, saas_source_purge_records, saas_quota_windows,
  saas_vector_cleanup_tasks,
  saas_jti_replay
to culva_api;
grant select, insert, update, delete on
  placement_events, placement_current, audit_events,
  saas_sources, saas_candidates, saas_extraction_jobs, saas_job_outbox,
  saas_purge_records, saas_source_purge_records, saas_quota_windows,
  saas_vector_cleanup_tasks,
  saas_jti_replay
to culva_recall_worker;
grant usage, select on all sequences in schema public to culva_api, culva_recall_worker;
grant culva_core_tenant to culva_api, culva_recall_worker;
grant select, insert, update on saas_memory_fences to culva_control;

-- PostgreSQL 15+: public schema CREATE is no longer granted by default.
-- Required so apply_core_schema / ensure_schema can issue CREATE TABLE at startup.
grant create on schema public to culva_api, culva_recall_worker;

-- Both saas_api (culva_api) and extraction_worker (culva_recall_worker) run the same
-- ensure_schema() at startup which issues ALTER TABLE on every table.  A single table
-- can only have one owner, so we introduce a shared DDL role and grant it to both
-- service users.  PostgreSQL allows any member of an owning role to ALTER the table.
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'culva_table_owner') then
    create role culva_table_owner nologin nosuperuser nobypassrls;
  end if;
end $$;
grant culva_table_owner to culva_api, culva_recall_worker;
-- superuser (culva_app) also gets it so migration scripts can transfer ownership later
do $$
begin
  if not pg_has_role(current_user, 'culva_table_owner', 'member') then
    execute format('grant culva_table_owner to %I', current_user);
  end if;
end $$;

-- Fleet-wide extraction admission is shared by saas_api and extraction_worker.
-- Provision it in this privileged, idempotent bootstrap so startup order can
-- never make either app role the owner or cause a GRANT ownership race.
create table if not exists culva_extraction_admission(
  fleet text primary key,
  active_count integer not null default 0 check (active_count >= 0),
  updated_at timestamptz not null default now(),
  check (fleet <> '')
);
alter table culva_extraction_admission owner to culva_table_owner;
grant select, insert, update on culva_extraction_admission to culva_api, culva_recall_worker;

alter table records owner to culva_table_owner;
alter table archived_records owner to culva_table_owner;
alter table authority_events owner to culva_table_owner;
alter table topic_edges owner to culva_table_owner;
alter table core_scope_revisions owner to culva_table_owner;
alter table tenant_embedding_state owner to culva_table_owner;
alter table placement_events owner to culva_table_owner;
alter table placement_current owner to culva_table_owner;
alter table audit_events owner to culva_table_owner;
alter table saas_sources owner to culva_table_owner;
alter table saas_candidates owner to culva_table_owner;
alter table saas_extraction_jobs owner to culva_table_owner;
alter table saas_job_outbox owner to culva_table_owner;
alter table saas_quota_windows owner to culva_table_owner;
alter table saas_jti_replay owner to culva_table_owner;
alter table saas_memory_fences owner to culva_table_owner;
alter table culva_schema_versions owner to culva_table_owner;
alter table culva_extraction_admission owner to culva_table_owner;
alter table saas_purge_records owner to culva_table_owner;
alter table saas_source_purge_records owner to culva_table_owner;
alter table saas_vector_cleanup_tasks owner to culva_table_owner;
SQL
