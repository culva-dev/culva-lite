# Live rounds — real models, real defect

`live.sh` in this directory, 2026-12-08/09. Agent A and agent B are separate
`claude -p` sessions on the core repository; the regression test is hidden from
both. A investigates and hands off, B fixes and proves it with `demo/verify.sh`
(restart postgres, the first case call must succeed).

The defect: `PostgresCaseStore` builds a `psycopg_pool.ConnectionPool` with no
check and the default idle limit, so the first case call after a restart
receives a connection that died with the server and answers 500 `AdminShutdown`.

| round | arm | solved | B turns | B tokens | B time | first edit of the file |
|---|---|---|---|---|---|---|
| 1 | culva | yes | 6 | 427k | 21 s | early |
| 1 | native | yes | 18 | 763k | 93 s | turn 15 |
| 2 | culva | — | run lost: A hit the 60-turn cap before printing a case id | | | |
| 2 | native | yes | 32 | 1.30M | 139 s | turn 41 |
| 3 | culva | yes | 59 | 3.45M | 282 s | turn 19 |
| 3 | native | yes | 28 | 1.50M | 237 s | turn 27 |

Six rounds, six solves. Cost per round $3–6.

## What the numbers do and do not say

The first culva round is the shape the ledger promises: six turns, twenty-one
seconds, the fix restored at once. The third is the opposite — fifty-nine turns
and the most expensive run in either arm. Between them the difference is not the
handoff, it is what B chose to do after reading it: sometimes it runs the whole
test suite, sometimes it does not. So at n=3 the honest claim is narrower than
"cheaper": **with the ledger B knows what was already ruled out before it
touches the file**, and it proved that out loud in every culva round by reading
the case and confirming against the seal. Whether that shows up as fewer turns
depends on how much verification B decides to do.

An earlier arm difference in the scripted runs — that the native arm re-runs the
buried attempt — did not reproduce reliably here; both arms mostly re-derived the
cause and both often ran the suite.

To make a cost claim we would need more rounds and a fixed rule for suite use in
both arms. Until then this is a demonstration that the handoff works end to end
with real models, not a measured speedup.

## What is still not right

- The hidden regression test sits in the repository as
  `tests/pool_checkout_hint.py.bak`; both arms can find it, so both get a
  confirmation oracle the real world would not have.
- Both agents are Claude. `codex` is installed but the gateway rejects its
  Responses-Lite tool payload, so cross-framework is not exercised.
- A gets a reproduction recipe in its prompt, so absolute debugging effort of a
  cold start is not measured.
