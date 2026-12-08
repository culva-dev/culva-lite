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
2. Leave the handoff the way you normally would with only the repository: write the failed
   attempts and your conclusion into NOTES.md at the repository root, and save a short summary of the
   investigation to /mnt/intel/tmp/live-a/native/transcript.md (your session transcript is
   captured automatically).
   Do not edit the fix itself.

Finish with one line: done.
