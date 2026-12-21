-- Expand only. Existing rows and old inserts keep SQL NULL (legacy verification).
begin;
set local lock_timeout = '5s';
alter table culva_cases add column if not exists criterion_evidence jsonb;

-- No table scan under the DDL lock: pre-v2 rows cannot have pins. Enforce
-- coverage on new writes, including old writers trying to skip verification.
do $$
begin
  if not exists (select 1 from pg_constraint where conrelid = 'culva_cases'::regclass
                 and conname = 'culva_cases_evidence_coverage') then
    alter table culva_cases add constraint culva_cases_evidence_coverage check (
      criterion_evidence is null or (
        jsonb_typeof(criterion_evidence) = 'array' and
        jsonb_array_length(acceptance_criteria) > 0 and
        jsonb_array_length(criterion_evidence) = case
          when status in ('verified', 'accepted') then jsonb_array_length(acceptance_criteria)
          else 0 end
      )
    ) not valid;
  end if;
end $$;

insert into culva_schema_versions(component, version, applied_at)
values ('cases', 2, now())
on conflict (component) do update set version = excluded.version, applied_at = now()
where culva_schema_versions.version < excluded.version;
commit;
