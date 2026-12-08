#!/usr/bin/env python3
"""Show the decisive fields of a recall answer instead of the whole document."""
import json
import sys

raw = sys.stdin.read()
try:
    doc = json.loads(raw)
except Exception:
    print(raw.strip())
    raise SystemExit

decision = doc.get("evidence_decision") or {}
print("gate_reason:", decision.get("reason") or doc.get("gate_reason"))
source = (doc.get("evidence_source_ids") or [doc.get("source_id")] or [""])[0]
print("source_id:", source or "-")
texts = doc.get("evidence_texts") or []
if texts:
    print("text:", texts[0].strip().splitlines()[0][:120])
else:
    print("injected: 0 items")
