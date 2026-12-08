You are agent B. Agent A investigated a defect on this repository and has stopped; you never saw
its conversation.

The stack is running on port 28100 with the defect still in place: the first case call after
`docker restart culva-personal-postgres-1` answers 500 with `AdminShutdown`.

Agent A left NOTES.md in the repository root and its transcript at
/mnt/intel/tmp/live-a/native/transcript.md. Read them, fix the cause, verify with
`demo/verify.sh` (it restarts postgres and requires the first call to succeed), and report what
you changed. You do not need to open a case.
