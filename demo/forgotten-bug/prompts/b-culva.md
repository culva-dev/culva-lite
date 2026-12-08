You are agent B. Agent A investigated a defect on this repository and has stopped; its case is
CASE_ID. You never saw its conversation.

The stack is running on port 28100 with the defect still in place: the first case call after
`docker restart culva-personal-postgres-1` answers 500 with `AdminShutdown`.

Recover the state first:

    set -a; . docker/.env.personal; set +a
    export CULVA_LOCAL_STATE=/mnt/intel/tmp/demo-state.json CULVA_LOCAL_BASE_URL=http://127.0.0.1:28100
    PY=/mnt/intel/PROJGTU/SPM-Polaris/.venv/bin/python
    cat /mnt/intel/tmp/live-a/culva/envelope.json
    $PY -m integrations.personal.cli recall "why does the first case call fail after a postgres restart" --partition demo-live
    $PY -m integrations.personal.cli case-timeline CASE_ID

Then fix the cause the evidence points at, verify with `demo/verify.sh` (it restarts postgres and
requires the first call to succeed), attach the diff as an artifact, and move the case to
accepted through verifying and verified.

Do not restart from scratch: use what the case already says.
