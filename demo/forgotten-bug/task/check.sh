#!/usr/bin/env bash
# The acceptance check for this task: all twelve records land.
set -euo pipefail
port="${1:-9911}"
python3 "$(dirname "$0")/ingest.py" "http://127.0.0.1:$port" ${2:+"$2"} >/dev/null
n=$(curl -sf "http://127.0.0.1:$port/accepted" | python3 -c "import json,sys;print(json.load(sys.stdin)['accepted'])")
[ "$n" -ge 12 ] || { echo "accepted=$n < 12"; exit 1; }
echo "accepted=$n"
