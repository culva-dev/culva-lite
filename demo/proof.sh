#!/usr/bin/env bash
# The sixty-second proof: an answer with its source, two refusals with
# different reasons, and a sealed handoff envelope that verifies offline and
# then does not. Runs against the local stack on a throwaway partition.
#
#   bin/culva-local demo
set -uo pipefail
cd "$(dirname "$0")/.."

P="repo-demo"
envelope=$(mktemp)
trap 'rm -f "$envelope"' EXIT
culva() { bin/culva-local "$@"; }
indent() { sed 's/^/   /'; }
brief() { python3 demo/brief.py; }

start=$(date +%s%N)
culva remember "Retry cap is 3; upstream 502s spike under load." --topic ops \
  --partition "$P" --idempotency-key demo-0001 >/dev/null
for _ in $(seq 1 20); do
  answer=$(culva recall "What is the retry cap?" --partition "$P" 2>/dev/null) && break
  sleep 3
done
elapsed=$(( ($(date +%s%N) - start) / 1000000 ))

echo "== 1. a supported question"
printf '%s\n' "$answer" | brief | indent
source_id=$(printf '%s\n' "$answer" | sed -n 's/.*"source_id": *"\([^"]*\)".*/\1/p' | head -1)
echo "   answered in ${elapsed} ms, with the source it used"

echo
echo "== 2. a paraphrase with no shared term"
culva recall "How many attempts before giving up?" --partition "$P" 2>/dev/null | brief | indent

echo
echo "== 3. a partition that holds nothing"
culva recall "What is the retry cap?" --partition repo-demo-empty 2>/dev/null | brief | indent

echo
echo "== 4. a handoff envelope, sealed and verified offline"
case_id=""
for _ in $(seq 1 15); do
  case_id=$(culva case-create "demo case" --acceptance "recall answers with a source" \
    --partition "$P" 2>/dev/null | sed -n 's/.*"case_id": *"\([^"]*\)".*/\1/p')
  [ -n "$case_id" ] && break
  sleep 1
done
culva artifact "$case_id" "answer came from $source_id" --partition "$P" >/dev/null 2>&1
culva case-envelope "$case_id" --version 1 > "$envelope" 2>/dev/null

python3 demo/seal.py "$envelope"

echo
echo "1 answer with its source, 2 honest refusals, 1 sealed handoff. All local."
