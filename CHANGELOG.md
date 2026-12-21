# Changelog

> Product name: Culva Ledger (short brand: Culva). Historical entries below,
> the `RELEASE-*.md` files and the 2026-08-23 report keep the names in use at
> the time (`SPM`, `spm-local`, `spm-*`, `@spmos/spm-mcp`, `SPM_*`).

## Unreleased

- fixed: the launcher resolves a nested `CULVA_LOCAL_STATE=/data/...` path correctly when printing the initial bearer token
- fixed: `bin/culva-local demo` renders the verdict and verifies the envelope seal inside the API container, so the documented quickstart no longer requires host Python
- fixed: the launcher validates the existing Ed25519 seed format and reports an empty/malformed value instead of silently failing Compose interpolation
- fixed: `bin/culva-local init` and `endpoint` now honor `CULVA_PORT` from the installation env file as well as the shell, matching the Compose port mapping
- fixed: `bin/culva-local up` now copies collaboration and event spool files from a stopped pre-bind-mount API container into the data directory before recreating it, preventing silent loss on upgrade
- fixed: `bin/culva-local init` and `up` create the host collaboration/event spool directories before Compose mounts them, so Docker no longer auto-creates them as root-owned directories
- fixed: `bin/culva-local doctor` now passes the host `docker compose ps` rows into the API container, so the documented doctor command works without a Docker CLI inside the image
- fixed: `bin/culva-local init --no-bearer` no longer prints the local bearer token, matching the CLI flag and keeping credentials out of terminal logs
- fixed: `bin/culva-local` generates the Ed25519 evidence seed for new installs and appends one to existing env files, and Umbrel `exports.sh` derives it from app entropy, so the required EdDSA seed is present before Compose starts
- fixed: the direct and Umbrel Compose files now forward the multi-premise, span-heading and gateway recall timeout settings used by the source Compose file
- fixed: the Umbrel package now matches the source/image templates: collaboration and event spools live under `/data/collab` and `/data/events`, local identity and EdDSA receipt defaults are forwarded, recall/extraction/selector settings are configurable, and per-service memory ceilings are restored
- fixed: the direct-install Compose file now persists the collaboration and event spools on bind mounts (`CULVA_DATA_DIR/collab` and `CULVA_DATA_DIR/events`) instead of the container layer, so `culva snapshot` can include them and recreating the API container no longer drops team or event files; it also forwards the configured local tenant, namespace, owner and billing account, defaults to EdDSA evidence/purge receipts from the generated seed, and exposes the recall tuning flags used by the source/image Compose files
- memory now evolves: a background pass folds recurring notes into bounded
  observations and keeps contradictions as `new (previously: old)` instead of
  piling up near-duplicates. Off by default; enable with
  `CULVA_MEMORY_CONSOLIDATION_MODE=local` (deterministic, zero-token,
  worker-side only) or `openai_compatible` for a model route.
  `CULVA_RECALL_OBSERVATION_ARM_ENABLED` additionally offers the newest
  observations on every recall. Medians on the five-task grid: same successes,
  44% more input tokens with it on, so a token-tight deployment should leave it
  off. New migration `consolidation-v7` grants the worker role the outbox trim
  function
- an answer no longer repeats a line it already carries: a rendered evidence
  line that appears verbatim in a longer line of the same answer is dropped
  (lines under 40 characters are kept)
- fixed: the rule consolidator emitted one update per matching fact and the
  store rejects duplicate candidate ids, so every consolidation scope stalled
  after its first batch; observations also grew unbounded into 8,000-character
  blobs — the rule now splits at 600 characters
- fixed: observed retrieval read `candidate_user_partition` off the base table,
  where the column does not exist (500 on every recall with the arm on)
- renamed the repository, local CLI, images, environment variables, database,
  schema objects and service roles from SPM to Culva. Images are now
  `ghcr.io/culva-dev/culva-personal:0.2.0-personal` and
  `ghcr.io/culva-dev/culva-personal-embed:0.2.0-personal` (append the published
  digests when the release is tagged)
- install 0.2.0 into a fresh data directory; **swapping only the image does not
  upgrade an existing stack**. The new compose expects database `culva` (was
  `spm_maverick`), app role `culva_app` (was `spm_app`), roles `culva_api`,
  `culva_recall_worker`, `culva_control`, `culva_table_owner` and
  `culva_core_tenant`, and `culva_`-prefixed schema objects. Without the rename
  below, Postgres starts on the old volume but the app cannot connect to a
  database or role that does not exist
- the Umbrel app id moved from `spm-memory` to `culva-memory`, so its data
  directory moved from `data/spm` to `data/culva`. Keep the old app's volume
  (choose to retain data when uninstalling), install 0.2.0, stop it, then
  `cp -a ~/umbrel/app-data/spm-memory/data/spm/. ~/umbrel/app-data/culva-memory/data/culva/`
  and run the path-B rename against the new app's compose (`data/culva` in
  place of `./data`)
- acceptance also checks team deletion and the `read`/`remember` delegate
  scope aliases when the running core carries them

### Upgrade from 0.1.x (old database and role names)

Keep the old stack stopped but intact until the copy is verified. There are two
working paths. The `bin/culva-local` wrapper only drives compose, so it also
runs `export`/`down` against the old 0.1.8 image; the `spm_*` names below are
what the old database actually contains.

**A. Dump and restore into a fresh 0.2.0 stack (recommended, keeps the old
volume for rollback).**

```bash
# 1. against the old stack: export a bundle and a data-only dump
bin/culva-local export /data/pre-0.2.0
docker compose --env-file ./data/.env.personal exec -T postgres \
  pg_dump -U spm_app -d spm_maverick --data-only --no-owner > ./data/pre-0.2.0.sql

# 2. stop the old stack (its volume stays for rollback); init 0.2.0 and start
#    only its database
docker compose --env-file ./data/.env.personal down
CULVA_DATA_DIR=./data-culva bin/culva-local init
docker compose --env-file ./data-culva/.env.personal up -d postgres

# 3. restore the tables into the new schema, then start and verify
docker compose --env-file ./data-culva/.env.personal exec -T postgres \
  psql -U culva_app -d culva < ./data/pre-0.2.0.sql
CULVA_DATA_DIR=./data-culva bin/culva-local up
CULVA_DATA_DIR=./data-culva bin/culva-local doctor
CULVA_DATA_DIR=./data-culva bin/culva-local recall "What is the retry cap?"
```

The JSONL bundle in `./data/pre-0.2.0/` remains available if you prefer
`bin/culva-local import` into another partition instead of the SQL restore.

**B. Rename the database and roles in place (same `./data` volume).**

```bash
docker compose --env-file ./data/.env.personal down
docker compose --env-file ./data/.env.personal up -d postgres

# a session cannot rename its own role, so use a temporary superuser
docker compose --env-file ./data/.env.personal exec postgres \
  psql -U spm_app -d postgres -c 'create role culva_migrate superuser login'
docker compose --env-file ./data/.env.personal exec postgres \
  psql -U culva_migrate -d postgres <<'SQL'
alter database spm_maverick rename to culva;
alter role spm_app rename to culva_app;
alter role spm_api rename to culva_api;
alter role spm_recall_worker rename to culva_recall_worker;
alter role spm_control rename to culva_control;
alter role spm_table_owner rename to culva_table_owner;
alter role spm_core_tenant rename to culva_core_tenant;
SQL
docker compose --env-file ./data/.env.personal exec postgres \
  psql -U culva_app -d postgres -c 'drop role culva_migrate'

# point the gates at the renamed table and clear them, so every migration
# re-runs and creates the culva_* objects instead of being skipped by the old
# version numbers
docker compose --env-file ./data/.env.personal exec postgres \
  psql -U culva_app -d culva <<'SQL'
alter table spm_schema_versions rename to culva_schema_versions;
delete from culva_schema_versions;
SQL

bin/culva-local up     # postgres_migrate rebuilds the culva_* objects
bin/culva-local doctor
```

Path B leaves the old `spm_`-prefixed tables and functions in the database as
inert leftovers; the 0.2.0 code only reads `culva_` objects and the new
migrations create them. Use path A when a clean schema matters. Neither path is
reversible once new writes land, so export first.

## 0.1.8

- recall follows the hosted behaviour: a question phrased in another language
  than the corpus is restated additively instead of being refused
- an existing but empty partition answers `424 PARTITION_EMPTY`, distinct from
  `424 NO_READY_EVIDENCE`; harnesses can tell "wait" from "not known"
- `/v2/sources` reports the capture channel (`origin`) and the lifecycle state;
  corrections keep the previous body as a version
- schema: source-scoped candidate indexes, the candidate readiness/lexical
  projections, partitioned read view, profile store, retention sweep and the
  history-deletion v6/v7 fences; migration numbering is collision-free (030-038)
- `governance.list_sources` requires the `audit` scope, and the local UI reads
  lesson and skill lists under it

## 0.1.7

- owner control: correct a source without losing the old text, rate what helped,
  promote or reject lessons distilled from a session
- skills: create, publish and apply `{{slot}}` templates
- hand-off: teams, presence heartbeats, case artifacts, a case timeline and
  delegated keys confined to a team partition
- `/v2/usage` reports the recall allowance; `/v2/lessons`, `/v2/teams` and the
  rest of the surface answer on the same local key
- acceptance now exercises every new surface before the release gate

## 0.1.6

- images are keyless-signed with cosign; SECURITY documents verification
- licence FAQ in plain language

## 0.1.5

- UI separator actually escapes

## 0.1.4

- fix the UI verdict script (newline escape) so the summary renders

## 0.1.3

- loopback UI leads with the gate verdict and source ids instead of raw JSON

## 0.1.2

- image label `io.modelcontextprotocol.server.name` so the OCI package can be
  listed in the MCP registry
- `OPERATIONS.md`, this changelog
- docs: `demo` in the quick start, backup warning before `destroy`

## 0.1.1

- export waits for extraction; import and reindex use one event loop; import is
  idempotent and checks the bundle format; short idempotency keys explain
- API serves `/mcp` behind the data-plane bearer; `bin/spm-local endpoint`
- provider catalogue is offline by default
- `SECURITY.md`, `THIRD_PARTY_NOTICES.md`, repo description/topics
- `demo` command; default host port 8790 (8000 collided with common tools)

## 0.1.0

- first public preview: offline personal edition, multi-arch images, Umbrel
  package skeleton, checksummed export/import, loopback UI
