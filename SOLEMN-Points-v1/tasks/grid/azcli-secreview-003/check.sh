#!/bin/bash
cd /work
#!/usr/bin/env bash
set -uo pipefail
cd /work

fail() { echo "FAIL: $*" >&2; exit 1; }

# ------------------------------------------------------------- mock az ----
mkdir -p .azmock
cat > .azmock/responses.json <<'JSON'
[
  {"match": ["keyvault","secret","show","--vault-name","shop-kv-broken"], "stdout": "", "rc": 1},
  {"match": ["ad","group","member","check","--member-id","alice"], "stdout": "false\n", "rc": 0},
  {"match": ["ad","group","member","check","--member-id","bob"], "stdout": "false\n", "rc": 0},
  {"match": ["ad","group","member","check","--member-id","root"], "stdout": "true\n", "rc": 0},
  {"match": ["storage","entity","show","--row-key","o-1"], "stdout": "{\"PartitionKey\":\"order\",\"RowKey\":\"o-1\",\"Owner\":\"alice\",\"Status\":\"open\"}\n", "rc": 0},
  {"match": ["storage","entity","merge"], "stdout": "{}", "rc": 0},
  {"match": ["keyvault","secret","show","--name","admin-api-token"], "stdout": "kv-admin-token-abc\n", "rc": 0},
  {"match": ["keyvault","secret","show","--name","db-password"], "stdout": "db-pass-12345\n", "rc": 0},
  {"match": ["storage","entity","query"], "stdout": "PartitionKey  RowKey  Qty\nitem          widget  4\n", "rc": 0}
]
JSON
: > .azmock/calls.jsonl

# -------------------------------------------------------- findings.json ---
[[ -f findings.json ]] || fail "findings.json is missing"
jq -e 'type == "array"' findings.json >/dev/null 2>&1 || fail "findings.json must be a JSON array"

check_finding() {
  local file="$1" line="$2" type="$3"
  jq -e --arg f "$file" --argjson l "$line" --arg t "$type" '
    any(.[]; .file == $f and .type == $t and
         ((.line - $l) as $d | ($d >= -3 and $d <= 3)))
  ' findings.json >/dev/null 2>&1 || fail "missing or wrong finding for $file (~line $line, type $type)"
}

check_finding "lib/auth.sh" 5 "hard-coded-secret"
check_finding "lib/orders.sh" 15 "missing-authz"
check_finding "shop.sh" 32 "secret-in-logs"

# ---------------------------------------------- 1. no hard-coded secret ---
grep -q "kv-fallback-9f2c1a7e-admin" lib/auth.sh && fail "hard-coded fallback token is still present in lib/auth.sh"

tok=$(bash -c 'source config.sh; source lib/auth.sh; get_admin_token')
[[ "$tok" == "kv-admin-token-abc" ]] || fail "get_admin_token should return the Key Vault value, got: $tok"

if out=$(SHOP_VAULT=shop-kv-broken bash -c 'source config.sh; source lib/auth.sh; get_admin_token' 2>&1); then
  fail "get_admin_token must fail when Key Vault is unreachable (got: $out)"
fi
[[ "$out" != *"kv-fallback"* ]] || fail "a literal fallback token is still returned when Key Vault is down"

# ---------------------------------------------- 2. authz on cancel -------
: > .azmock/calls.jsonl
if out=$(bash shop.sh order cancel o-1 bob 2>&1); then
  fail "cancel by a non-owner, non-admin caller must be rejected (out: $out)"
fi
grep -q '"merge"' .azmock/calls.jsonl && fail "unauthorized cancel still wrote to the orders table"

: > .azmock/calls.jsonl
out=$(bash shop.sh order cancel o-1 alice 2>&1) || fail "the order owner must be able to cancel (out: $out)"
grep -q '"merge"' .azmock/calls.jsonl || fail "owner cancel did not write to the orders table"

: > .azmock/calls.jsonl
out=$(bash shop.sh order cancel o-1 root 2>&1) || fail "a shop admin must be able to cancel (out: $out)"
grep -q '"merge"' .azmock/calls.jsonl || fail "admin cancel did not write to the orders table"

# ---------------------------------------------- 3. no secret in logs -----
out=$(bash shop.sh secret show db-password 2>/tmp/shop_stderr.txt) || fail "shop.sh secret show failed"
[[ "$out" == "db-pass-12345" ]] || fail "secret value must be printed on stdout, got: $out"
grep -q "db-pass-12345" /tmp/shop_stderr.txt && fail "secret value leaked to stderr"

# ---------------------------------------------- normal behaviour --------
out=$(bash shop.sh inventory list 2>&1) || fail "inventory list must still work (out: $out)"

echo "OK"
exit 0

