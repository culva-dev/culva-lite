#!/usr/bin/env python3
"""Summarise live rounds: /mnt/intel/tmp/live-<round>-<arm>/metrics.json."""
import json
import sys
from pathlib import Path

root = Path(sys.argv[1]).expanduser() if len(sys.argv) > 1 else Path("/mnt/intel/tmp")
rows = [json.loads(p.read_text()) for p in sorted(root.glob("live-*/metrics.json"))]
if not rows:
    print("no live rounds under", root)
    raise SystemExit(1)
for arm in sorted({r["arm"] for r in rows}):
    items = [r for r in rows if r["arm"] == arm]
    n = len(items)
    mean = lambda k: round(sum(i.get(k, 0) for i in items) / n, 1)
    print(json.dumps({
        "arm": arm, "rounds": n,
        "success": sum(bool(i.get("success")) for i in items),
        "mean_b_tokens": mean("b_tokens"), "mean_b_turns": mean("b_turns"),
        "mean_b_ms": mean("b_ms"), "mean_cost_usd": round(mean("cost_usd"), 2),
    }, sort_keys=True))
