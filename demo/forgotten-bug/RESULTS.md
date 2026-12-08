# Results — five rounds, both arms

Run 2026-12-08 against a local Personal stack, `1.1.0rc3`, partitions
`demo-r<N>-<arm>`. Raw runs under `/mnt/intel/tmp/forgotten-bug/`.

| | culva | native |
|---|---|---|
| rounds | 5 | 5 |
| task succeeded | 5 | 5 |
| **repeated A's failed attempt** | **0** | **5** |
| case closed by adjudication | 5 | 0 (nothing to close) |
| mean handoff | 807 ms | 40 ms |
| mean context | 3,320 est. tokens | 446 est. tokens |
| envelope verified / tamper caught | 5 / 5 | — |

## Reading it

Every native round re-ran the ten-per-call batch that A had already buried. The
notes file said the batch "did not work" but not why, so B had to find out
again. That is the whole difference: A's conclusion survived in one arm and not
the other.

The cost is real and it is not small. The culva arm carried about seven times
more context and took about twenty times longer to start, because the envelope
is a document and it is fetched and parsed. The native arm is cheap and fast and
gets there — one wasted round trip later.

Adjudication only exists on the culva side. The native arm has no record of what
was needed or proved, so "done" is whatever B says; the culva arm could not close
the case until an artifact existed.

The seal held in every round and one altered character broke it in every round,
offline, with no service call — `envelope_intact` and `envelope_tamper_detected`
in each `metrics.json`.

## What these numbers are not

Both agents are scripted, so variance is low and the tokens are a
characters-over-four estimate. The native arm's "B retries first" is a rule, not
a model's choice. Five rounds of one small task say nothing about a hard one.

The next honest step is one run of this against a real second harness, where B's
choice is made by a model and the retry may or may not happen.
