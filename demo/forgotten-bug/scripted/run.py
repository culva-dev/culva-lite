#!/usr/bin/env python3
"""One case, one arm: the forgotten-bug handoff demo.

    python3 demo/forgotten-bug/run.py --arm culva  --round 1
    python3 demo/forgotten-bug/run.py --arm native --round 1

Both arms run the same task and the same two scripted agents. The only
difference is what survives between them.
"""
import argparse
import hashlib
import json
import shutil
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


def start_api(port: int) -> subprocess.Popen:
    proc = subprocess.Popen([sys.executable, str(HERE / "fake_api.py"), str(port)])
    for _ in range(50):
        done = subprocess.run(["curl", "-sf", "-o", "/dev/null", f"http://127.0.0.1:{port}/accepted"])
        if done.returncode == 0:
            return proc
        time.sleep(0.1)
    raise SystemExit("the stand-in endpoint never came up")


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--arm", choices=["culva", "native"], required=True)
    ap.add_argument("--round", type=int, required=True)
    ap.add_argument("--keep", action="store_true")
    args = ap.parse_args()

    probe = subprocess.run(["curl", "-sf", "-o", "/dev/null", "http://127.0.0.1:8790/readyz"])
    if probe.returncode != 0:
        raise SystemExit("no stack on 127.0.0.1:8790 — run bin/culva-local init && bin/culva-local up first")

    out = Path("/mnt/intel/tmp/forgotten-bug") / f"r{args.round}-{args.arm}"
    if out.exists():
        shutil.rmtree(out)
    out.mkdir(parents=True)
    task = out / "task"
    shutil.copytree(HERE / "task", task)

    partition = f"demo-r{args.round}-{args.arm}"
    base = 9910 + args.round * 10
    a_api = base + 1
    b_port = base + 2 if args.arm == "native" else a_api
    api = start_api(a_api)
    b_proc = start_api(base + 2) if args.arm == "native" else None
    metrics = {"arm": args.arm, "round": args.round, "partition": partition}

    try:
        first = run([str(task / "check.sh"), str(a_api)])
        metrics["first_attempt_ok"] = first.returncode == 0
        transcript = out / "a_transcript.log"
        transcript.write_text(first.stdout + first.stderr)

        a = run([sys.executable, str(HERE / "agent_a.py"), "--arm", args.arm,
                 "--out", str(out), "--partition", partition,
                 "--transcript", str(transcript), "--notes", str(out / "NOTES.md"),
                 "--check", str(task / "check.sh")], cwd=ROOT)
        if a.returncode != 0:
            raise SystemExit(f"agent A failed: {a.stderr[-400:]}")
        case = json.loads(a.stdout.strip().splitlines()[-1]).get("case")

        b = run([sys.executable, str(HERE / "agent_b.py"), "--arm", args.arm,
                 "--out", str(out), "--partition", partition,
                 "--notes", str(out / "NOTES.md"), "--check", str(task / "check.sh"),
                 "--task", str(task), "--port", str(b_port), "--transcript", str(transcript)], cwd=ROOT)
        if b.returncode != 0:
            raise SystemExit(f"agent B failed: {b.stderr[-400:]}")
        view = json.loads((out / "b_view.json").read_text())
        metrics.update(view)

        second = run([str(task / "check.sh"), str(b_port)])
        metrics["check_after_b"] = second.returncode == 0

        if args.arm == "culva":
            envelope = (out / "envelope.json").read_bytes()
            metrics["context_chars"] += len(envelope)
            document = json.loads(envelope)
            stored = document.pop("envelope_sha256", "")
            body = json.dumps(document, sort_keys=True, separators=(",", ":"), ensure_ascii=False)
            metrics["envelope_intact"] = hashlib.sha256(body.encode()).hexdigest() == stored
            # Offline tamper check: change one character and expect the seal to break.
            document["owner"] = str(document.get("owner", "")) + "x"
            body = json.dumps(document, sort_keys=True, separators=(",", ":"), ensure_ascii=False)
            metrics["envelope_tamper_detected"] = hashlib.sha256(body.encode()).hexdigest() != stored
            run(["bin/culva-local", "artifact", case, "ingest.py now paces one record per call",
                 "--topic", "artifact", "--partition", partition], cwd=ROOT)
            run(["bin/culva-local", "case-update", case, "--expected-version", "1", "--status", "verifying"], cwd=ROOT)
            verified = run(["bin/culva-local", "case-update", case, "--expected-version", "2", "--status", "verified"], cwd=ROOT)
            accepted = run(["bin/culva-local", "case-update", case, "--expected-version", "3", "--status", "accepted"], cwd=ROOT)
            metrics["adjudication"] = "accepted" if accepted.returncode == 0 else (
                "verified" if verified.returncode == 0 else "blocked")
        else:
            metrics["adjudication"] = "none"

        metrics["tokens_est"] = round(metrics["context_chars"] / 4)
        metrics["repeated_failure"] = bool(metrics.get("retried_failed_attempt"))
        metrics["success"] = bool(metrics["check_after_b"]) and metrics["adjudication"] in ("accepted", "none")
        (out / "metrics.json").write_text(json.dumps(metrics, indent=2, sort_keys=True))
        print(json.dumps({k: metrics[k] for k in ("arm","round","success","repeated_failure","adjudication","handoff_ms","tokens_est")}))
        return 0
    finally:
        api.terminate()
        if b_proc:
            b_proc.terminate()


if __name__ == "__main__":
    sys.exit(main())
