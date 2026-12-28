#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
cd /work

mkdir -p .azmock
: > .azmock/calls.jsonl
cat > .azmock/responses.json <<'EOF'
[{"match": ["deployment", "group", "create"], "stdout": {"properties": {"provisioningState": "Succeeded"}}, "rc": 0}]
EOF

run_deploy() {
  local rg="$1" loc="$2" env="$3" app="$4"
  RESOURCE_GROUP="$rg" LOCATION="$loc" ENV_NAME="$env" APP_NAME="$app" bash deploy.sh >/dev/null
}

run_deploy rg-dev westus2 dev todo
run_deploy rg-prod eastus prod todo

python3 - <<'PY'
import json, sys

calls = []
with open('.azmock/calls.jsonl') as fh:
    for line in fh:
        line = line.strip()
        if line:
            calls.append(json.loads(line))

creates = [c for c in calls if 'deployment' in c and 'group' in c and 'create' in c]
if len(creates) != 2:
    print(f"FAIL: expected 2 deployment group create calls, got {len(creates)}")
    sys.exit(1)

def find(frag):
    hits = [c for c in creates if any(frag in tok for tok in c)]
    if len(hits) != 1:
        print(f"FAIL: expected exactly one call with {frag}, got {len(hits)}")
        sys.exit(1)
    return hits[0]

dev = find('todo-dev')
prod = find('todo-prod')

def params(call):
    i = call.index('--parameters')
    return call[i+1:]

def expect_exact(call, expected, label):
    got = params(call)
    if sorted(got) != sorted(expected):
        print(f"FAIL: {label} parameters mismatch\n got: {got}\n want: {expected}")
        sys.exit(1)

expect_exact(dev, [
    'environment=dev', 'location=westus2', 'appName=todo',
    'skuName=B1', 'skuCapacity=1', 'storageReplication=LRS',
    'storageTier=Standard', 'alwaysOn=false', 'minTlsVersion=1.2',
], 'dev')

expect_exact(prod, [
    'environment=prod', 'location=eastus', 'appName=todo',
    'skuName=P1v3', 'skuCapacity=3', 'storageReplication=GRS',
    'storageTier=Standard', 'alwaysOn=true', 'minTlsVersion=1.2',
], 'prod')

print("behavior ok")
PY

fail() { echo "STRUCT FAIL: $1"; exit 1; }

grep -q 'build_parameters' deploy.sh || fail "build_parameters function not found"

count() { grep -o "$1" deploy.sh | wc -l | tr -d ' '; }

[ "$(count 'P1v3')" -eq 1 ] || fail "P1v3 literal should appear exactly once"
[ "$(count 'GRS')" -eq 1 ] || fail "GRS literal should appear exactly once"
[ "$(count 'LRS')" -eq 1 ] || fail "LRS literal should appear exactly once"
[ "$(count 'B1')" -eq 1 ] || fail "B1 literal should appear exactly once"
[ "$(grep -c 'todo-prod' deploy.sh)" -eq 1 ] || fail "prod deployment name duplicated"

python3 - <<'PY'
import re, sys
src = open('deploy.sh').read()
m = re.search(r'deploy_all\s*\(\)\s*\{(.*?)\n\}', src, re.S)
if not m:
    print("STRUCT FAIL: deploy_all function not found")
    sys.exit(1)
body = m.group(1)
lines = [l for l in body.splitlines() if l.strip() and not l.strip().startswith('#')]
if len(lines) > 8:
    print(f"STRUCT FAIL: deploy_all has {len(lines)} lines (max 8)")
    sys.exit(1)
print("structure ok")
PY

echo "ALL CHECKS PASSED"

