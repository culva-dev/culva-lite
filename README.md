# Culva Ledger

Memory for agents that has to show its source. Answers are backed by a stored
text or refused with a machine-readable reason; nothing is filled in.

Everything runs on your machine: Postgres with pgvector and a bundled ONNX
embedding model. No account, no telemetry, no external API. This repository
holds the deployment assets; the runtime images are public on GHCR and the core
is proprietary under the [Community licence](LICENSE-COMMUNITY.md).

## Prove it in sixty seconds

Two commands. `demo` writes a fact, asks for it, asks badly, asks an empty
partition, then seals a handoff envelope and checks the seal offline.

```bash
git clone https://github.com/culva-dev/culva-lite && cd culva-lite
bin/culva-local init && bin/culva-local up && bin/culva-local demo
```

What you should see, in this order:

1. **An answer with its source** — the stored text plus the `source_id` it came
   from, and how long it took.
2. **A refusal with a reason** — a paraphrase that shares no term is
   `no_semantic_support`, not a plausible guess.
3. **An empty partition refuses too** — `no_candidate`, which is a different
   fact from "nothing matched".
4. **A sealed envelope** — a case snapshot whose SHA-256 verifies offline, and
   stops verifying when one character changes.

![passed verdict with source](docs/verdict-passed.png)

![refused verdict with reason](docs/verdict-refused.png)

The same four things are in the loopback UI at <http://127.0.0.1:8790/local>,
by hand, and in the acceptance script that has to pass before a release.

## What is actually in there

One local API, a CLI and an MCP stdio server over the same partitioned store.
Everything below is shipped and exercised by the acceptance script:

- an evidence gate that returns `gate_passed`, `no_candidate`, `no_semantic_support`
  or `UNKNOWN` — recall exits non-zero on anything but `passed`, so scripts fail
  closed;
- correct a source in place with its version history, and record feedback;
- archive a session, distil it into pending lessons, promote or reject them;
- draft, publish and render skills with slot inputs;
- case artifacts, a case timeline, and handoff envelopes bound to a case version
  (a stale request gets `409`, not the wrong state);
- teams, presence heartbeats and delegated keys confined to a team's partitions;
- export/import with checksums, per-source purge, partition wipe, signed
  lifecycle webhooks and recall usage in `/v2/usage`.

Partitions are per repository by default — the checkout path or git remote is
hashed — so two projects never mix without configuring anything.

## Limits, stated up front

Recall is lexical-first: a paraphrase with no shared term in the index is
refused even when a human would connect it. The gate protects against invention;
it narrows recall. `UNKNOWN` and a refusal are normal answers here, and a client
should have a path for them.

The span index is a no-op, images are amd64 and arm64, and a Raspberry Pi has not
been run yet. Distillation uses a local rule extractor unless `OPENAI_BASE_URL`
points at a model. Signed licences are still open. This is a preview.

## Wire an agent to it

Register the stdio server — no URL, no key:

```bash
claude mcp add culva -- "$PWD/bin/culva-local" mcp
```

Or in the CLI, which is the supported path for remember/recall/forget:

```bash
bin/culva-local remember "Retry cap is 3; upstream 502s spike under load."
bin/culva-local recall  "What is the retry cap?"
bin/culva-local forget  <source_id>
```

[demo/forgotten-bug](demo/forgotten-bug) is the handoff experiment: one bug, two
agents, with the ledger and without it, measured on real models.

Full steps, the state file and the CLI: [INSTALL.md](INSTALL.md). Backup,
restore and upgrade: [OPERATIONS.md](OPERATIONS.md). Every image digest is
signed keyless; [SECURITY.md](SECURITY.md) has the `cosign verify` command.
History: [CHANGELOG.md](CHANGELOG.md).

## Licence

[Community Edition](LICENSE-COMMUNITY.md); the everyday questions (team use,
consulting, redistribution, forks) are answered in plain language in the
[licence FAQ](LICENSE-FAQ.md). The MCP client is MIT in its own repository; it is
`@culva/culva-mcp` once npm has the new name, and installs today as
`@spmos/spm-mcp`.
