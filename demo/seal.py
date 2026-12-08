#!/usr/bin/env python3
"""Print that the envelope seal verifies offline, and that one change breaks it."""
import hashlib
import json
import sys

document = json.loads(open(sys.argv[1]).read())
stored = document.pop("envelope_sha256", "")


def digest(value):
    body = json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False)
    return hashlib.sha256(body.encode()).hexdigest()


print("   case:", document["case_id"], "version:", document["state_version"])
print("   seal:", stored[:16] + "…")
print("   verifies offline:", digest(document) == stored)
document["owner"] = "someone-else"
print("   one changed character breaks it:", digest(document) != stored)
