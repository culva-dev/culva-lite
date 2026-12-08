#!/usr/bin/env python3
"""Summarise rounds.

    aggregate.py           # scripted rounds under /mnt/intel/tmp/forgotten-bug
    aggregate.py --live    # live rounds under /mnt/intel/tmp
"""
import json
import sys
from pathlib import Path

live = "--live" in sys.argv
args = [a for a in sys.argv[1:] if a != "--live"]
root = Path(args[0] if args else ("/mnt/intel/tmp" if live else "/mnt/intel/tmp/forgotten-bug"))
pattern = "live-*/metrics.json" if live else "r*-*/metrics.json"
keys = ("b_tokens", "b_turns", "b_ms", "tokens_est", "handoff_ms")

rows = [json.loads(p.read_text()) for p in sorted(root.glob(pattern))]
if not rows:
    print("no rounds under", root)
    raise SystemExit(1)

for arm in sorted({r["arm"] for r in rows}):
    items = [r for r in rows if r["arm"] == arm]
    mean = lambda k: round(sum(i.get(k, 0) or 0 for i in items) / len(items), 1)
    print(json.dumps({
        "arm": arm,
        "rounds": len(items),
        "success": sum(bool(i.get("success")) for i in items),
        **{f"mean_{k}": mean(k) for k in keys},
    }, sort_keys=True))
