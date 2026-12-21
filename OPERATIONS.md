# Backup, restore, upgrade

The data directory (`./data` by default) holds the Postgres cluster and the
secret file. Everything else is disposable. There is no encryption at rest;
put the disk encryption you trust underneath.

## How memory evolves

Re-ingesting the same notes, or writing the same fact twice, leaves duplicate
rows behind. A background pass folds recurring facts into **observations**: one
bounded record per recurring statement, with the facts that cite it. When a
later note contradicts an earlier one, the observation keeps both states in
order (`new (previously: old)`), so history survives a rewrite. Nothing is
deleted on the fast recall path, and a deleted source takes its observations
with it.

It is off by default. Enable it per deployment:

```bash
CULVA_MEMORY_CONSOLIDATION_MODE=local bin/culva-local up   # deterministic, zero-token
```

`local` is a rule that runs in the worker only while extraction is idle and
costs no model tokens. `openai_compatible` asks a model instead — set
`CULVA_MEMORY_CONSOLIDATION_*` or the `OPENAI_*` route; claims come out
shorter and better targeted at token cost. `off` (the default) disables it.

Measured cost, one seed, five recall tasks: successes identical (4/5 either
way), input tokens +44% (median 200k → 288k per session) with the pass on,
because observation records are longer than the facts they replace and the
agent reads them. Turn it on when the store will live for months and recall
quality matters more than the payload; leave it off for a tight token budget.

Observations are recallable on their own. Set
`CULVA_RECALL_OBSERVATION_ARM_ENABLED=true` to also offer the newest ones next
to raw notes on every recall; this costs a little latency and is off by
default.

## Backup

```bash
bin/culva-local export /data/backup-$(date +%F)
```

`export` waits for in-flight extraction (`--wait`, default 120 s) and writes a
checksummed JSONL bundle. Copy the bundle off the machine. Verify it before you
need it:

```bash
cd /data/backup-YYYY-MM-DD && sha256sum -c CHECKSUMS
```

## Restore into a fresh stack

```bash
bin/culva-local init
bin/culva-local up
bin/culva-local import /data/backup-YYYY-MM-DD
```

Import is idempotent for the same bundle; importing it twice counts the second
pass without duplicating.

## Upgrade

1. Export first (above).
2. Read the release notes and the new digests.
3. Pull the new images, then `bin/culva-local up`.
4. Run `bin/culva-local doctor` and one known `recall`.

If the old API container was created before the collaboration and event
spools moved to bind mounts, stop it without removing it. `bin/culva-local up`
then copies its files into `data/collab` and `data/events` before recreating
it. For direct `docker compose` upgrades or manual recovery, copy them first;
otherwise the new mounts hide the container-layer files:

```bash
docker compose stop saas_api
docker cp <old-api-container>:/app/collab/. data/collab/
docker cp <old-api-container>:/app/events/. data/events/
bin/culva-local up
```

`bin/culva-local` also appends a generated `CULVA_EVIDENCE_ED25519_PRIVATE_KEY`
to an older `.env.personal` once. If you run `docker compose` directly, add
that 64-hex value yourself before starting the new Compose file.

To pin a version, set `CULVA_IMAGE` and `CULVA_EMBED_IMAGE` to the released
`tag@sha256` pair.

## Rollback

Set `CULVA_IMAGE` / `CULVA_EMBED_IMAGE` back to the previous pair, `bin/culva-local
down`, then `up`. Database migrations are forward-only; restoring a bundle into
a fresh stack is the safe path if a migration changed the schema.

## Disaster recovery

Secrets live in `./data/.env.personal`. Without them the database cannot be
opened. Keep the bundle and the env file together, offline, with the same care
as the machine.

## Model route and extraction load

Extraction runs the local rule extractor unless `CULVA_MEMORY_MODEL_MODE=openai_compatible`
and `OPENAI_BASE_URL` / `OPENAI_API_KEY` / `OPENAI_EXTRACTION_MODEL` are set. The route is the
stack's only outbound call and carries source text.

| Variable | Default | Use |
|---|---|---|
| `CULVA_EXTRACTION_TIMEOUT_SECONDS` | `480` | Read timeout per provider call |
| `CULVA_EXTRACTION_BATCH_SOURCES` | `8` | Sources per call; long sources split again by size |
| `CULVA_WORKER_EXTRACTION_CONCURRENCY` | `4` | Worker threads |
| `CULVA_QUOTA_MAX_QUEUE_DEPTH` | `100` | Pending jobs before ingest answers 429 |
| `CULVA_LOCAL_REQUESTS_PER_MINUTE` | `120` | Plan window; raise it for a bulk import |

A bulk import over the default window answers `429 BACKPRESSURE` and the CLI retries; raise the
window and the queue depth for large loads. Reasoning models can spend the whole output budget
before the answer, so a route to one needs the timeout above, not a smaller one.
