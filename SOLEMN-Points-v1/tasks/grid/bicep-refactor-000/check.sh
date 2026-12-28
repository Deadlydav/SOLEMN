#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
cd /work

bicep build main.bicep >/dev/null

python3 - <<'PY'
import json, sys

with open('main.json') as f:
    t = json.load(f)

params = t.get('parameters', {})
variables = t.get('variables', {})
resources = t.get('resources', [])

def fail(msg):
    print('CHECK FAILED:', msg, file=sys.stderr)
    sys.exit(1)

# behaviour checks (pass on starting and solution)
storage = [r for r in resources if r.get('type') == 'Microsoft.Storage/storageAccounts']
if len(storage) == 3:
    names = sorted(r['name'] for r in storage)
    if names != ['invoiceeu001', 'invoiceuk001', 'invoiceus001']:
        fail(f'unexpected storage account names: {names}')
    for r in storage:
        if r['sku']['name'] != 'Standard_LRS':
            fail(f'unexpected sku for {r["name"]}: {r["sku"]["name"]}')
        if r['kind'] != 'StorageV2':
            fail(f'unexpected kind for {r["name"]}')
        if r['properties'].get('minimumTlsVersion') != 'TLS1_2':
            fail(f'unexpected minimumTlsVersion for {r["name"]}')
        if r['properties'].get('allowBlobPublicAccess') is not False:
            fail(f'allowBlobPublicAccess not false for {r["name"]}')
        for k in ['environment', 'currency', 'taxRate', 'retention', 'multiplier']:
            if k not in r.get('tags', {}):
                fail(f'missing tag {k} on {r["name"]}')
elif len(storage) == 1 and 'copy' in storage[0]:
    r = storage[0]
    if r['kind'] != 'StorageV2':
        fail('unexpected kind for storage loop')
    if r['properties'].get('minimumTlsVersion') != 'TLS1_2':
        fail('unexpected minimumTlsVersion for storage loop')
    if r['properties'].get('allowBlobPublicAccess') is not False:
        fail('allowBlobPublicAccess not false for storage loop')
    for k in ['environment', 'currency', 'taxRate', 'retention', 'multiplier']:
        if k not in r.get('tags', {}):
            fail(f'missing tag {k} on storage loop')
else:
    fail(f'unexpected storage resource count: {len(storage)}')

# structural checks (only solution)
def check_param(name, **kwargs):
    if name not in params:
        fail(f'missing parameter: {name}')
    p = params[name]
    for key, expected in kwargs.items():
        if key == 'allowed':
            if p.get('allowedValues') != expected:
                fail(f'{name}.allowedValues expected {expected}, got {p.get("allowedValues")}')
        elif key == 'default':
            if p.get('defaultValue') != expected:
                fail(f'{name}.defaultValue expected {expected}, got {p.get("defaultValue")}')
        elif key == 'min':
            if p.get('minValue') != expected:
                fail(f'{name}.minValue expected {expected}, got {p.get("minValue")}')
        elif key == 'max':
            if p.get('maxValue') != expected:
                fail(f'{name}.maxValue expected {expected}, got {p.get("maxValue")}')
        elif key == 'minLength':
            if p.get('minLength') != expected:
                fail(f'{name}.minLength expected {expected}, got {p.get("minLength")}')
        elif key == 'maxLength':
            if p.get('maxLength') != expected:
                fail(f'{name}.maxLength expected {expected}, got {p.get("maxLength")}')
        else:
            fail(f'unknown check {key}')

check_param('location', default='westeurope')
check_param('environment', allowed=['dev', 'test', 'prod'], default='dev')
check_param('currency', allowed=['USD', 'EUR', 'GBP'], default='USD')
check_param('taxRate', min=0, max=100, default=20)
check_param('invoiceRetentionDays', min=30, max=365, default=90)
check_param('storageSku', allowed=['Standard_LRS', 'Standard_GRS', 'Standard_ZRS'], default='Standard_LRS')
check_param('jurisdictions', minLength=1, maxLength=5, default=['us', 'eu', 'uk'])

for name in ['location', 'environment', 'currency', 'taxRate', 'invoiceRetentionDays', 'storageSku', 'jurisdictions']:
    desc = params[name].get('metadata', {}).get('description')
    if not desc:
        fail(f'{name} is missing a @description decorator')

if 'taxMultiplier' not in variables:
    fail('missing variable taxMultiplier')
if 'multiplier' in variables:
    fail('old variable multiplier still present')
if 'tax' in variables or 'days' in variables:
    fail('old hardcoded variables tax/days still present')

looped = [r for r in storage if 'copy' in r]
if len(looped) != 1:
    fail(f'expected exactly one storage resource with copy loop, found {len(looped)}')
copy = looped[0]['copy']
if copy.get('name') != 'invoiceStorage':
    fail(f'unexpected copy name: {copy.get("name")}')
if copy.get('count') != "[length(parameters('jurisdictions'))]":
    fail(f'unexpected copy count: {copy.get("count")}')

print('ALL CHECKS PASSED')
PY

