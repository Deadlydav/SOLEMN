#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
cd /work

if [ ! -f diagnosis.json ]; then
  echo "FAIL: diagnosis.json not found"
  exit 1
fi

jq -e '.root_cause == "role_assignment_guid_omits_principal_id"' diagnosis.json > /dev/null \
  || { echo "FAIL: diagnosis.json root_cause is wrong"; exit 1; }
jq -e '.file == "main.bicep"' diagnosis.json > /dev/null \
  || { echo "FAIL: diagnosis.json file is wrong"; exit 1; }

bicep build main.bicep --outfile /tmp/main.json > /dev/null

python3 - <<'PY'
import json, re, sys

with open('/tmp/main.json') as f:
    template = json.load(f)

nodes = []

def walk(node):
    if isinstance(node, dict):
        if isinstance(node.get('type'), str):
            nodes.append(node)
        for value in node.values():
            walk(value)
    elif isinstance(node, list):
        for value in node:
            walk(value)

walk(template)

types = {n['type'] for n in nodes}
for required in ('Microsoft.OperationalInsights/workspaces', 'Microsoft.Storage/storageAccounts'):
    if required not in types:
        print(f"FAIL: required resource {required} is missing")
        sys.exit(1)

role_assignments = [n for n in nodes if n['type'] == 'Microsoft.Authorization/roleAssignments']
if len(role_assignments) < 3:
    print(f"FAIL: expected 3 role assignments, found {len(role_assignments)}")
    sys.exit(1)

names = []
for ra in role_assignments:
    name = ra.get('name', '')
    if not (name.startswith('[guid(') and name.endswith(')]')):
        print(f"FAIL: role assignment name is not a guid() expression: {name}")
        sys.exit(1)
    args = name[len('[guid('):-2]
    principal = ra.get('properties', {}).get('principalId', '')
    match = re.search(r"parameters\('([^']+)'\)", principal)
    if not match:
        print(f"FAIL: unexpected principalId expression: {principal}")
        sys.exit(1)
    if f"parameters('{match.group(1)}')" not in args:
        print(f"FAIL: guid() arguments ({args}) do not include principal {match.group(1)}")
        sys.exit(1)
    names.append(name)

if len(set(names)) != len(names):
    print("FAIL: role assignment names are not unique")
    sys.exit(1)

print("PASS: role assignment names are unique and derived from their principal")
PY

