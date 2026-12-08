#!/usr/bin/env python3
"""A batch endpoint that refuses more than 3 writes a second.

Stands in for a real provider so the demo is offline and deterministic.
"""
import json
import sys
import time
from http.server import BaseHTTPRequestHandler, HTTPServer

WINDOW = []
LIMIT = 3
ACCEPTED = []


class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        now = time.monotonic()
        while WINDOW and now - WINDOW[0][0] > 1.0:
            WINDOW.pop(0)
        length = int(self.headers.get("content-length", "0"))
        body = json.loads(self.rfile.read(length) or b"{}")
        records = body.get("records", [])
        admitted = sum(count for _, count in WINDOW)
        if admitted + len(records) > LIMIT:
            self.send_response(429)
            self.send_header("retry-after", "1")
            self.end_headers()
            self.wfile.write(b'{"error":"rate_limited"}')
            return
        WINDOW.append((now, len(records)))
        ACCEPTED.extend(records)
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps({"accepted": len(body.get("records", []))}).encode())

    def do_GET(self):
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps({"accepted": len(ACCEPTED)}).encode())

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 9911
    HTTPServer(("127.0.0.1", port), Handler).serve_forever()
