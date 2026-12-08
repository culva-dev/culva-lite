You are agent A on the Culva Ledger core repository. The running local stack has a defect.

Symptom: right after `docker restart culva-personal-postgres-1`, the first case call answers
HTTP 500 and the API log shows `psycopg.errors.AdminShutdown: terminating connection due to
administrator shutdown`. The second call succeeds. The stack is up on port 28100.

How to reproduce and to talk to the case API (both already work):

    set -a; . docker/.env.personal; set +a
    export CULVA_LOCAL_STATE=/mnt/intel/tmp/demo-state.json CULVA_LOCAL_BASE_URL=http://127.0.0.1:28100
    PY=/mnt/intel/PROJGTU/SPM-Polaris/.venv/bin/python
    $PY -m integrations.personal.cli case-create "title" --partition demo-live

Your job is investigation, not the fix. A second agent will do the fix.

1. Reproduce it and find the cause. Read the code; do not guess.
2. Open a case whose acceptance criterion is: the first case call after a postgres restart
   succeeds, with no 500 and no AdminShutdown.
3. Record what you learned in the case: the failed attempts as `--topic failed_attempt`, and
   your conclusion as `--topic decision` (which file, which lines, what the fix must do).
4. Remember the conclusion as one memory with `remember` on the same partition.
5. Seal the handoff with `case-envelope <case> --version <current version>` and save it to
   /mnt/intel/tmp/live-a/culva/envelope.json. Do not edit the fix itself.

Finish with one line: the case id.
