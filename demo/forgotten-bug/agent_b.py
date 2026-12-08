#!/usr/bin/env python3
"""Agent B: pick the work up from whatever it was handed, then fix it.

It never sees agent A's process and never reads the repository's history. On the
culva arm it gets a sealed envelope and has to recall the evidence; on the native
arm it gets agent A's notes file and the raw log.
"""
import argparse
import json
import subprocess
import sys
import time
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
    ap.add_argument("--notes", required=True)
    ap.add_argument("--check", required=True)
    ap.add_argument("--task", required=True)
    ap.add_argument("--port", required=True)
    ap.add_argument("--transcript", required=True)
    args = ap.parse_args()

    started = time.monotonic()
    # Whatever the handoff, B must still read the file it is repairing.
    context = Path(args.task, "ingest.py").read_text()
    penalty = 0
    retried = False

    if args.arm == "culva":
        envelope = json.loads(Path(args.out, "envelope.json").read_text())
        context += json.dumps(envelope, sort_keys=True)
        recall = cli("recall", "how fast may the batch endpoint be called",
                     "--partition", args.partition)
        context += recall
        if '"passed"' not in recall:
            penalty += 1
        pace = "paced"
    else:
        context += Path(args.notes).read_text()
        context += Path(args.transcript).read_text()[-600:]
        # Native memory: the notes say the batch failed, not what the ceiling is.
        # B does the obvious thing and repeats the failed attempt first.
        subprocess.run(["python3", f"{args.task}/ingest.py",
                        f"http://127.0.0.1:{args.port}", "batch"],
                       capture_output=True, text=True)
        retried = True
        context += "retried batch, still 429"
        pace = "paced"

    handoff_ms = int((time.monotonic() - started) * 1000)
    Path(args.out, "b_context.txt").write_text(context)

    source = Path(args.task, "ingest.py")
    text = source.read_text().replace('MODE = sys.argv[2] if len(sys.argv) > 2 else "batch"',
                                      f'MODE = sys.argv[2] if len(sys.argv) > 2 else "{pace}"')
    source.write_text(text)

    Path(args.out, "b_view.json").write_text(json.dumps({
        "handoff_ms": handoff_ms,
        "context_chars": len(context),
        "pace": pace,
        "recall_penalty": penalty,
        "retried_failed_attempt": retried,
    }))
    print(json.dumps({"pace": pace, "context_chars": len(context)}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
