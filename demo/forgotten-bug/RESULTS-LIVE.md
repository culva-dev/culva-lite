# Live rounds — real models, real defect

`live.sh` in this directory, 2026-12-08/09. Agent A and agent B are separate
`claude -p` sessions on the core repository; the regression test is hidden from
both. A investigates and hands off, B fixes and proves it with
`demo/verify.sh` (restart postgres, the first case call must succeed).

The defect: `PostgresCaseStore` builds a `psycopg_pool.ConnectionPool` with no
check and the default idle limit, so the first case call after a restart
receives a connection that died with the server and answers 500 `AdminShutdown`.

## Numbers

| | culva handoff | notes + transcript |
|---|---|---|
| rounds | | |
| success | | |
| B turns (mean) | | |
| B tokens (mean) | | |
| B time (mean) | | |
| first edit of the file, turn | | |
| cost per round | | |

## Reading it

(filled after the rounds)

## What is still not right

- The hidden regression test sits in the repository as
  `tests/pool_checkout_hint.py.bak`; both arms can find it, so both get a
  confirmation oracle the real world would not have. The comparison between arms
  is still fair, the absolute success rate is optimistic.
- Both agents are Claude. `codex` is installed but the gateway rejects its
  Responses-Lite tool payload, so cross-framework is not exercised here.
- The task was chosen from our own history and agent A gets a reproduction
  recipe in its prompt: turn-count and token differences are meaningful, but the
  absolute debugging effort of a cold start is not measured.
