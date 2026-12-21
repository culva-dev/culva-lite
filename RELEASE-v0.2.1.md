# Culva Personal 0.2.1

Images (linux/amd64, pinned by digest):

- `ghcr.io/culva-dev/culva-personal:0.2.1-personal@sha256:2247f51ea5ea1e89705f0882b23f30b109183c31e020f53e864e38356e2b0da5`
- `ghcr.io/culva-dev/culva-personal-embed:0.2.1-personal@sha256:edf3219409ddbaef690f6c6338df40199cd00ca7a054b545542076b4a4f5e8de`

Built from `culva-dev/culva-core` commit `afd69feb19dadd4b53851859350e2cf2cce2d85a`
(tag `v0.2.1-personal`).

## Changes since 0.2.0

- Personal recall: a full task request without a question clause now keeps
  corpus-carried terms from directive clauses (for example "draft a reply",
  "do not send") while question clauses stay on the frozen lexical floor.
  Identifiers and proper names remain mandatory; the directive-clause support
  is enabled by default in `compose.yml` and can be set to `false` with
  `CULVA_RECALL_DIRECTIVE_CLAUSE_SUPPORT_ENABLED=false`.
- Span index works on pgvector; local page reads the stored memory fence;
  ingestion topic may be empty; delete returns the signed purge receipt.
- Gateway and extraction fixes (thinking detection by model name, extraction
  timeout and output reserve, worker row-security context, job capability TTL).
- Proxy wrappers and provider patchers are removed; MCP and CLI guidance
  updated for task handoffs and the local skill.

## Upgrading

The compose files pin the new digest and add migrations 039 (`cases-v2`) and
040 (`artifact-audit-v1`); back up the data volume before switching, then run
`docker compose up -d` so `postgres_migrate` applies them. The embed image bakes `BAAI/bge-small-zh-v1.5`
(512 dimensions); keep the same model and dimensions unless you reindex.
