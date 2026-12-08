-- Cases: the object a handoff hangs off (v0.1).
--
-- state_version is optimistic concurrency: every update names the version it
-- read and a stale write is a miss, never an overwrite. Acceptance criteria are
-- fixed after create so a contributor cannot rewrite the bar after the fact.

begin;

create table if not exists culva_cases (
  tenant_id text not null,
  namespace_id text not null,
  account_epoch bigint not null default 1,
  namespace_generation bigint not null default 1,
  case_id text not null,
  user_partition text not null default '',
  title text not null,
  status text not null default 'open'
    check (status in ('open','blocked','verifying','verified','accepted')),
  state_version integer not null default 1 check (state_version > 0),
  owner_actor text not null,
  acceptance_criteria jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (tenant_id, namespace_id, account_epoch, namespace_generation, case_id)
);

create index if not exists culva_cases_active_idx
  on culva_cases (tenant_id, namespace_id, account_epoch, namespace_generation,
                  status, updated_at desc);

grant select, insert, update, delete on culva_cases to culva_api, culva_recall_worker;

insert into culva_schema_versions(component, version, applied_at)
values ('cases', 1, now())
on conflict (component) do update set
  version = greatest(culva_schema_versions.version, excluded.version),
  applied_at = now();

commit;
