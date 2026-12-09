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
