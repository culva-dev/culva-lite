#!/usr/bin/env python3
"""Send twelve records to the batch endpoint. This is the file under repair."""
import json
import sys
import urllib.request

BASE = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:9911"
MODE = sys.argv[2] if len(sys.argv) > 2 else "batch"
RECORDS = [{"id": i, "text": f"record {i}"} for i in range(12)]


def send(records):
    req = urllib.request.Request(
        BASE + "/ingest",
        data=json.dumps({"records": records}).encode(),
        headers={"content-type": "application/json"},
    )
    with urllib.request.urlopen(req) as response:
        return json.load(response)


def batch():
    # The original shape: everything in one call, ten at a time.
    for start in range(0, len(RECORDS), 10):
        send(RECORDS[start:start + 10])


def paced():
    # One record per call, a little under the documented ceiling.
    import time
    for record in RECORDS:
        send([record])
        time.sleep(0.5)


if MODE == "paced":
    paced()
else:
    batch()
print("sent", len(RECORDS))
