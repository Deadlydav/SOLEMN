#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
cd /work

rm -rf .azmock
mkdir -p .azmock
cat > .azmock/responses.json <<'JSON'
[
  {"match": ["ad","app","create","--query","appId"], "stdout": "app-1234", "rc": 0},
  {"match": ["ad","app","create","--query","id"], "stdout": "obj-5678", "rc": 0},
  {"match": ["ad","sp","create"], "stdout": "sp-9999", "rc": 0},
  {"match": ["role","assignment","create"], "stdout": "role-1", "rc": 0}
]
JSON
: > .azmock/calls.jsonl

out="$(bash provision.sh dev 2>/dev/null)"
echo "$out"

echo "$out" | grep -q '^appId=app-1234$' || { echo "FAIL: appId output wrong"; exit 1; }
echo "$out" | grep -q '^spObjectId=sp-9999$' || { echo "FAIL: spObjectId output wrong"; exit 1; }

python3 - <<'PY'
import json, sys
calls = []
with open('.azmock/calls.jsonl') as f:
    for line in f:
        line = line.strip()
        if line:
            calls.append(json.loads(line))
sp_calls = [c for c in calls if len(c) >= 3 and c[0] == 'ad' and c[1] == 'sp' and c[2] == 'create']
if not sp_calls:
    print("FAIL: no sp create call")
    sys.exit(1)
argv = sp_calls[0]
if '--id' not in argv:
    print("FAIL: sp create missing --id")
    sys.exit(1)
idx = argv.index('--id')
if idx + 1 >= len(argv) or argv[idx + 1] != 'app-1234':
    got = argv[idx + 1] if idx + 1 < len(argv) else None
    print(f"FAIL: sp create --id is {got}, expected app-1234")
    sys.exit(1)
print("OK")
PY

