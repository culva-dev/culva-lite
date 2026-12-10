# Culva Ledger

Give the next agent the decision, the original source and the work still to do.

**Example: prepare a team meeting.** A researcher saves three interview notes.
An editor drafts a brief, then learns two notes came from the same person.
The next agent can check the originals, correct the count to two participants
and carry the counting rule into the next report after review.

Everything runs on your machine: Postgres with pgvector and a bundled ONNX
embedding model. No account, no telemetry, no external API. This repository
holds the deployment assets; the runtime images are public on GHCR and the core
is proprietary under the [Community licence](LICENSE-COMMUNITY.md).

## Check a local handoff

After setup, `demo` writes a fact, asks for it, tries a paraphrase, asks an empty
partition, then seals a handoff envelope and checks the seal offline.

```bash
git clone https://github.com/culva-dev/culva-lite && cd culva-lite
bin/culva-local init && bin/culva-local up && bin/culva-local demo
```

What you should see, in this order:

1. **An answer with its source** — the stored text plus the `source_id` it came
   from, and elapsed time including ingestion and polling.
2. **A refusal with a reason** — a paraphrase that shares no term is
   `no_semantic_support`, not a plausible guess.
3. **An empty partition refuses too** — `no_candidate`, which is a different
   fact from "nothing matched".
4. **A sealed envelope** — a case snapshot whose SHA-256 verifies offline, and
   stops verifying when one character changes.

![passed verdict with source, sample demo output](docs/verdict-passed.png)

![refused verdicts with reasons, sample demo output](docs/verdict-refused.png)

Try saving and recalling a note in the local UI at <http://127.0.0.1:8790/local>.

## What is actually in there

One local API, a CLI and an MCP stdio server over the same partitioned store.
The local workflow includes:

- a recall result with a source or a refusal reason such as `no_candidate`
  or `no_semantic_support` — check the exit status before using the result;
- memory that evolves in the background: the same note written twice folds into
  one observation, a changed one keeps `new (previously: old)`, and an answer
  does not repeat a line it already carries;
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

Recall runs lexical and dense legs over a span index; a paraphrase with no
shared term can still be refused when neither leg finds a supporting span. The
gate protects against invention; it narrows recall. `UNKNOWN` and a refusal are
normal answers here, and a client should have a path for them.

Images are amd64 and arm64, and a Raspberry Pi has not been run yet. Distillation uses a local rule extractor unless `OPENAI_BASE_URL`
points at a model. Signed licences are still open. This is a preview.

## Wire an agent to it

Register the stdio server — no URL, no key:

```bash
claude mcp add culva -- "$PWD/bin/culva-local" mcp
```

Use a trusted local client: it acts with the permissions of this installation.
The [agent instructions](https://github.com/culva-dev/culva-mcp/blob/main/docs/agent-instructions.md)
use the legacy server name `spm`. If you registered `culva` above, use `culva`
when referring to the server in your project instructions.

Or try a decision in the CLI. Wait for the source to become searchable before
asking the second question, then compare its source ID with the write receipt.

```bash
bin/culva-local remember "For the research brief, count participants, not interview notes."
bin/culva-local recall "How do we count participants for the research brief?"
```

[demo/forgotten-bug](demo/forgotten-bug) is the handoff experiment: one bug, two
agents, with the ledger and without it, measured on real models.

Full steps, the state file and the CLI: [INSTALL.md](INSTALL.md). Backup,
restore and upgrade: [OPERATIONS.md](OPERATIONS.md). See [SECURITY.md](SECURITY.md) for the `cosign verify` command.
History: [CHANGELOG.md](CHANGELOG.md).

## Licence

[Community Edition](LICENSE-COMMUNITY.md); the everyday questions (team use,
consulting, redistribution, forks) are answered in plain language in the
[licence FAQ](LICENSE-FAQ.md). The separate [MCP relay](https://github.com/culva-dev/culva-mcp) has its own MIT licence.
