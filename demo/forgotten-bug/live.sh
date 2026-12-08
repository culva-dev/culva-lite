#!/usr/bin/env bash
# One live round with real models: agent A investigates, agent B resumes.
#   ./live.sh culva  1     # ledger handoff
#   ./live.sh native 1     # notes file handoff
set -uo pipefail
arm="${1:?arm}"; round="${2:?round}"
WT=/mnt/intel/PROJGTU/SPM-Polaris-wt-bug
here="$(cd "$(dirname "$0")" && pwd)"
out="/mnt/intel/tmp/live-$round-$arm"
rm -rf "$out"; mkdir -p "$out"
mkdir -p "/mnt/intel/tmp/live-a/$arm"

cd "$WT" || exit 1
git checkout -- integrations/casebook/store.py 2>/dev/null
rm -f NOTES.md

stats() { python3 -c "
import json,sys
last={}
for line in sys.stdin:
    line=line.strip()
    if not line: continue
    try: ev=json.loads(line)
    except Exception: continue
    if ev.get('type')=='result': last=ev
print(json.dumps({k:last.get(k) for k in ('duration_ms','num_turns','usage','total_cost_usd','result')}))"; }

echo "== agent A ($arm)"
claude -p "$(cat "$here/prompts/a-$arm.md")" --dangerously-skip-permissions --verbose \
  --output-format stream-json --max-turns 120 > "$out/a.jsonl" 2>"$out/a.err"
stats < "$out/a.jsonl" > "$out/a.stats.json"
case_id=$(python3 - "$out/a.jsonl" <<'PYX'
import json, re, sys
found = ""
for line in open(sys.argv[1]):
    try:
        ev = json.loads(line)
    except Exception:
        continue
    blob = json.dumps(ev, ensure_ascii=False)
    m = re.search(r"case_[0-9a-f]{20}", blob)
    if m:
        found = m.group(0)
print(found)
PYX
)
echo "case=${case_id:-none}"
if [ "$arm" = "culva" ] && [ -z "$case_id" ]; then echo "agent A produced no case id"; exit 1; fi

python3 - "$out" <<'PYX'
import json, pathlib, sys
out = pathlib.Path(sys.argv[1])
lines = []
for line in (out / "a.jsonl").read_text().splitlines():
    try:
        ev = json.loads(line)
    except Exception:
        continue
    msg = ev.get("message") or {}
    for block in msg.get("content") or []:
        if isinstance(block, dict) and block.get("text"):
            lines.append(block["text"])
        elif isinstance(block, dict) and block.get("type") == "tool_use":
            lines.append(f"[{block.get('name')}] {json.dumps(block.get('input'), ensure_ascii=False)[:400]}")
(out / "a.transcript.txt").write_text("\n\n".join(lines))
PYX

echo "== agent B"
prompt=$(sed -e "s/CASE_ID/$case_id/g" -e "s#TRANSCRIPT#$out/a.transcript.txt#" "$here/prompts/b-$arm.md")
claude -p "$prompt" --dangerously-skip-permissions --verbose \
  --output-format stream-json --max-turns 120 > "$out/b.jsonl" 2>"$out/b.err"
stats < "$out/b.jsonl" > "$out/b.stats.json"

echo "== verify"
bash demo/verify.sh > "$out/verify.log" 2>&1
if grep -q '^PASS' "$out/verify.log"; then success=true; else success=false; fi

python3 - "$out" "$arm" "$round" "$case_id" "$success" <<'PY'
import json, pathlib, sys
out, arm, rnd, case, success = sys.argv[1:6]
a = json.loads(pathlib.Path(out, "a.stats.json").read_text())
b = json.loads(pathlib.Path(out, "b.stats.json").read_text())
def tok(s):
    u = s.get("usage") or {}
    return sum(v for k, v in u.items() if k.endswith("_tokens") and isinstance(v, int))
m = {
    "arm": arm, "round": int(rnd), "case": case, "success": success == "true",
    "a_tokens": tok(a), "b_tokens": tok(b),
    "a_ms": a.get("duration_ms"), "b_ms": b.get("duration_ms"),
    "a_turns": a.get("num_turns"), "b_turns": b.get("num_turns"),
    "cost_usd": round((a.get("total_cost_usd") or 0) + (b.get("total_cost_usd") or 0), 4),
}
pathlib.Path(out, "metrics.json").write_text(json.dumps(m, indent=2, sort_keys=True))
print(json.dumps({k: m[k] for k in ("arm","round","success","a_tokens","b_tokens","b_ms","b_turns")}))
PY
