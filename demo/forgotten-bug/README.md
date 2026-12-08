# The forgotten bug

One case. Two agents. Zero lost context.

Agent A hits a rate limit, works out the ceiling, records the failed attempt and
the decision, then stops. Agent B picks the case up in a fresh process and fixes
the client without redoing A's dead end. The same task runs a second time with
the handoff an agent normally has: a notes file and the raw log.

```bash
# needs a running stack: bin/culva-local init && bin/culva-local up
python3 demo/forgotten-bug/run.py --arm culva  --round 1
python3 demo/forgotten-bug/run.py --arm native --round 1
```

Each run prints one JSON line and writes `metrics.json` under
`/mnt/intel/tmp/forgotten-bug/r<round>-<arm>/`.

## What is under test

The task is a twelve-record ingest against an endpoint that admits three records
per second. The first attempt sends ten per call and is refused; the fix is to
space single calls out. The bug is small on purpose: what is being measured is
the handoff, not the debugging.

| | culva arm | native arm |
|---|---|---|
| What A leaves | a case with the failed attempt and the decision, sealed in an envelope | a `NOTES.md` and the raw log |
| What B does first | recalls the evidence, reads the sealed envelope | reads the notes, retries the batch, reads the log |
| Adjudication | artifact required, then verified, then accepted | none |

## What is measured

- `handoff_ms` — from B starting to its first productive action.
- `context_chars` / `tokens_est` — the material B had to read; the four-to-one
  token estimate is a rough constant, not a tokenizer.
- `repeated_failure` — B re-runs the attempt A already buried.
- `success` — the task's check passes after B's fix.
- `adjudication` — whether the case may close, and what it took.
- `envelope_intact` / `envelope_tamper_detected` — the seal verifies, and one
  altered character breaks it without contacting the service.

## How honest this is

Both agents are **scripted**, not model-driven, so the numbers are repeatable and
free but they do model rather than observe an LLM. The control arm's "B retries
first" is a rule in `agent_b.py`, not something a model chose. The native arm
still gets the file under repair, so the comparison is about the handoff, not
about B's ability to read code.

A run with a real second harness is the next step and the results here should be
read as a floor for that.
