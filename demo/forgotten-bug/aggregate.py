#!/usr/bin/env python3
"""Collect the metrics of every finished round into one table."""
import json
import sys
from pathlib import Path

ROOT = Path("/mnt/intel/tmp/forgotten-bug")


def main() -> int:
    rows = []
    for path in sorted(ROOT.glob("r*-*/metrics.json")):
        rows.append(json.loads(path.read_text()))
    if not rows:
        print("no runs under", ROOT)
        return 1
    arms = {}
    for row in rows:
        arms.setdefault(row["arm"], []).append(row)
    for arm, items in sorted(arms.items()):
        n = len(items)
        mean = lambda key: round(sum(i.get(key, 0) for i in items) / n, 1)
        print(json.dumps({
            "arm": arm,
            "runs": n,
            "success": sum(bool(i.get("success")) for i in items),
            "repeated_failure": sum(bool(i.get("repeated_failure")) for i in items),
            "adjudicated": sum(1 for i in items if i.get("adjudication") == "accepted"),
            "mean_handoff_ms": mean("handoff_ms"),
            "mean_tokens_est": mean("tokens_est"),
            "seals_intact": sum(bool(i.get("envelope_intact")) for i in items),
            "tamper_detected": sum(bool(i.get("envelope_tamper_detected")) for i in items),
        }, sort_keys=True))
    return 0


if __name__ == "__main__":
    sys.exit(main())
