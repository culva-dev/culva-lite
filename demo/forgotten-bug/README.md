# The forgotten bug

One case. Two agents. Zero lost context.

Two ways to run it:

- **`live.sh`** — real models in two fresh sessions against the real core
  repository and a real stack. This is the one to believe.
- **`run.py`** — scripted, deterministic, free. Useful for a quick check, and
  the numbers it produces are a floor.

Agent A hits a defect, works out the cause, records the failed attempts and the
decision, then stops. Agent B picks the case up in a fresh session and fixes it
without redoing A's dead end. The same task runs again with the handoff an agent
normally has: a notes file and the raw log.

`live.sh` runs this on the core repository: the defect is a real one (the case
pool hands out a connection that died with postgres, so the first case call
after a restart answers 500 with `AdminShutdown`) and its regression test is
hidden from both agents. `scripted/run.py` runs a smaller version on a synthetic
twelve-record ingest.

```bash
# scripted, fast
python3 demo/forgotten-bug/scripted/run.py --arm culva  --round 1
python3 demo/forgotten-bug/scripted/run.py --arm native --round 1

# live, real models (needs the core worktree and a stack on 28100)
./demo/forgotten-bug/live.sh culva  1
./demo/forgotten-bug/live.sh native 1
```

Live rounds write `metrics.json` and both agent JSON results to
`/mnt/intel/tmp/live-<round>-<arm>/`; scripted rounds write theirs to
`/mnt/intel/tmp/forgotten-bug/r<round>-<arm>/` and print one JSON line.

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
first" is a rule in `scripted/agent_b.py`, not something a model chose. The native arm
still gets the file under repair, so the comparison is about the handoff, not
about B's ability to read code.

A run with a real second harness is the next step and the results here should be
read as a floor for that.
