#!/usr/bin/env python3
"""Fake `az` for offline checks. Logs argv (one JSON line per call) to $AZMOCK_LOG (default /work/.azmock/calls.jsonl).
Answers: /work/.azmock/responses.json = [{"match": ["group","list"], "stdout": <json or str>, "rc": 0}, ...]
first entry whose "match" tokens all appear in argv (in order) wins; default: "{}" rc 0."""
import json, os, sys
d = "/work/.azmock"; os.makedirs(d, exist_ok=True)
argv = sys.argv[1:]
with open(os.environ.get("AZMOCK_LOG", d + "/calls.jsonl"), "a") as f:
    f.write(json.dumps(argv) + "\n")
def sub(m, a):
    it = iter(a); return all(t in it for t in m)
try:
    rs = json.load(open(d + "/responses.json"))
except Exception:
    rs = []
for r in rs:
    if sub(r.get("match", []), argv):
        out = r.get("stdout", "")
        print(out if isinstance(out, str) else json.dumps(out)); sys.exit(r.get("rc", 0))
print("{}")
