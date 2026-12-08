begin;

create table if not exists culva_worker_fleet_expectations(
  fleet text primary key,
  expected_generation text not null,
  locked boolean not null default true,
  required_cells text[] not null default '{}',
  updated_at timestamptz not null default now(),
  check (fleet <> '' and expected_generation <> '')
);

create table if not exists culva_worker_registrations(
  fleet text not null,
  worker_id text not null,
  cell_id text not null,
  deployment_generation text not null,
  code_fingerprint text not null,
  config_fingerprint text not null,
  last_seen_at timestamptz not null default now(),
  primary key(fleet, worker_id),
  check (fleet <> '' and worker_id <> '' and cell_id <> '' and deployment_generation <> '')
);

create or replace function culva_enforce_extraction_worker_generation()
returns trigger language plpgsql as $$
declare
  v_expected text;
  v_locked boolean;
  v_actual text;
begin
  if new.state = 'extracting'
     and (old.state is distinct from new.state or old.leased_by is distinct from new.leased_by) then
    select expected_generation, locked into v_expected, v_locked
      from culva_worker_fleet_expectations where fleet = 'extraction';
    if found then
      v_actual := current_setting('app.worker_generation', true);
      if v_locked then
        raise exception using errcode='55000', message='WORKER_FLEET_ROLLOUT_LOCKED';
      end if;
      if coalesce(v_actual, '') <> v_expected then
        raise exception using errcode='55000', message='WORKER_VERSION_MISMATCH';
      end if;
    end if;
  end if;
  return new;
end $$;

drop trigger if exists enforce_extraction_worker_generation on saas_extraction_jobs;
create trigger enforce_extraction_worker_generation
before update on saas_extraction_jobs
for each row execute function culva_enforce_extraction_worker_generation();

alter table culva_worker_fleet_expectations owner to culva_table_owner;
alter table culva_worker_registrations owner to culva_table_owner;
grant select on culva_worker_fleet_expectations to culva_api, culva_recall_worker;
grant select, insert, update on culva_worker_registrations to culva_recall_worker;

insert into culva_schema_versions(component, version, applied_at)
values ('worker_generation_lock', 1, now())
on conflict(component) do update set
  version=greatest(culva_schema_versions.version, excluded.version),
  applied_at=case when culva_schema_versions.version < excluded.version then excluded.applied_at else culva_schema_versions.applied_at end;

commit;
