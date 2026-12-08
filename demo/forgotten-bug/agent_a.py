#!/usr/bin/env python3
"""Agent A: hit the bug, record what it learned, hand the work on.

culva arm  — state goes into the ledger: a case, the failed attempt, the
             decision, and a sealed envelope. Nothing is curated by hand.
native arm — state goes into the repository the way an agent's own notes
             normally do: a free-text file and a raw log.
"""
import argparse
import json
import subprocess
import sys
from pathlib import Path


def cli(*args: str) -> str:
    done = subprocess.run(["bin/culva-local", *args], capture_output=True, text=True)
    if done.returncode != 0:
        raise SystemExit(f"culva-local {' '.join(args)} failed: {done.stderr.strip()}")
    return done.stdout


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--arm", choices=["culva", "native"], required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--partition", required=True)
    ap.add_argument("--transcript", required=True)
    ap.add_argument("--notes", required=True)
    ap.add_argument("--check", required=True)
    args = ap.parse_args()

    observed = Path(args.transcript).read_text() if Path(args.transcript).exists() else ""

    if args.arm == "culva":
        cli("remember",
            "batch ingest endpoint rejects more than 3 writes per second; ten per "
            "call returns 429 with retry-after 1. Space the calls.",
            "--topic", "ingest", "--partition", args.partition,
            "--idempotency-key", f"demo-{args.partition}")
        case = json.loads(cli("case-create", "批量写入被限流",
                              "--acceptance", "twelve records all land",
                              "--partition", args.partition))["case_id"]
        cli("artifact", case, f"batch mode at ten per call:\n{observed}",
            "--topic", "failed_attempt", "--partition", args.partition)
        cli("artifact", case,
            "Decision: send one record per call and sleep ~0.34s, staying under the "
            "3/s ceiling instead of retrying the batch.",
            "--topic", "decision", "--partition", args.partition)
        envelope = cli("case-envelope", case, "--version", "1")
        Path(args.out, "envelope.json").write_text(envelope)
        print(json.dumps({"case": case, "observed": True}))
        return 0

    Path(args.notes).write_text(
        "ingest.py fails against the fake endpoint. Tried the batch path, it did not "
        "work; the log has the details. Needs another pass.\\n"
    )
    Path(args.out, "a_view.json").write_text(json.dumps({"case": None}))
    print(json.dumps({"case": None, "observed": True}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
