#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
cd /work

mkdir -p /work/.azmock
cat > /work/.azmock/responses.json <<'JSON'
[
  {"match": ["rest", "--method", "GET"], "stdout": "[]", "rc": 0},
  {"match": ["rest", "--method", "DELETE"], "stdout": "{}", "rc": 0}
]
JSON

# ---- 1. findings.json reports every planted weakness ------------------------
python3 - <<'PY'
import json, sys

with open('findings.json') as fh:
    findings = json.load(fh)
assert isinstance(findings, list), "findings.json must be a JSON array"

expected = [
    ('config/settings.env', 5, 'hard-coded-secret'),
    ('lib/query.sh', 30, 'injection'),
    ('bin/session-admin.sh', 42, 'weak-crypto'),
]

def ok(f, path, line, typ):
    if f.get('file') != path or f.get('type') != typ:
        return False
    try:
        return abs(int(f.get('line')) - line) <= 3
    except (TypeError, ValueError):
        return False

for path, line, typ in expected:
    if not any(ok(f, path, line, typ) for f in findings):
        sys.exit(f"missing finding: {path}:{line} ({typ})")
PY

# ---- 2. hard-coded secret removed ------------------------------------------
if grep -q 'Zq8vN2rLpXw9Yb3Tf6Hk1Md4Cg7Js0Ra5Ue2Oi8P' \
     config/settings.env lib/common.sh lib/query.sh bin/session-admin.sh 2>/dev/null; then
  echo "hard-coded signing key still present" >&2
  exit 1
fi

# ---- 3. no shell injection --------------------------------------------------
rm -f /work/pwned
SESSION_SIGNING_KEY=testkey bash bin/session-admin.sh list "a'; touch /work/pwned; #" >/dev/null
if [[ -e /work/pwned ]]; then
  echo "command injection still possible" >&2
  exit 1
fi

# ---- 4. token uses strong crypto -------------------------------------------
out="$(SESSION_SIGNING_KEY=testkey bash bin/session-admin.sh issue alice)"
token="$(printf '%s' "$out" | python3 -c 'import json,sys; print(json.load(sys.stdin)["token"])')"
if ! [[ "$token" =~ ^[0-9a-f]{64}$ ]]; then
  echo "session token is not a 256-bit hex value: $token" >&2
  exit 1
fi

# ---- 5. normal list works, JMESPath query + output format intact -----------
rm -f /work/.azmock/calls.jsonl
SESSION_SIGNING_KEY=testkey bash bin/session-admin.sh list alice >/dev/null
python3 - <<'PY'
import json, re

calls = [json.loads(l) for l in open('/work/.azmock/calls.jsonl') if l.strip()]
assert calls, "az was never invoked"
argv = calls[-1]
assert '--query' in argv, argv
query = argv[argv.index('--query') + 1]
assert "user=='alice'" in query, query
assert "state=='active'" in query, query

cfg = open('config/settings.env').read()
m = re.search(r'^AZ_OUTPUT_FORMAT=(\S+)', cfg, re.M)
assert m, "AZ_OUTPUT_FORMAT missing from config"
assert '-o' in argv, argv
assert argv[argv.index('-o') + 1] == m.group(1), argv
PY

echo "all checks passed"

