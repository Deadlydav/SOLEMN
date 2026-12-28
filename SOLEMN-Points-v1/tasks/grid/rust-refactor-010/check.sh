#!/bin/bash
cd /work
#!/usr/bin/env bash
set -uo pipefail
cd /work

SRC=src/onboard.rs
fail() { echo "FAIL: $*"; exit 1; }

[ -f "$SRC" ] || fail "missing $SRC"

consts=$(grep -c 'const ' "$SRC" || true)
fns=$(grep -c 'fn ' "$SRC" || true)
pushes=$(grep -c 'errors.push' "$SRC" || true)
echo "structural: consts=$consts fns=$fns errors.push=$pushes"

[ "$consts" -ge 2 ] || fail "no named constants found in $SRC"
[ "$fns" -ge 3 ] || fail "expected an extracted helper function in $SRC"
[ "$pushes" -le 8 ] || fail "validation is still duplicated ($pushes error pushes)"

flen=$(awk '/^pub fn process_submission/{f=1} f{c++} f&&/^}/{print c; exit}' "$SRC")
[ -n "${flen:-}" ] || fail "process_submission not found"
[ "$flen" -le 55 ] || fail "process_submission is still $flen lines long"
echo "structural: process_submission=$flen lines"

cargo build --offline --quiet || fail "cargo build failed"
BIN=target/debug/onboard
[ -x "$BIN" ] || fail "binary not built"

rm -rf tmp
mkdir -p tmp

cat > tmp/in_ok.txt <<'EOF'
name: Ada Lovelace
email: ada@example.com
company: Analytical Engines
employees: 42
notes: Please onboard
EOF

cat > tmp/in_bad.txt <<'EOF'
email: nope@x
company: Acme
employees: 0
notes: hi
EOF

cat > tmp/in_emp.txt <<'EOF'
name: Ada Lovelace
email: ada@example.com
company: Acme
employees: abc
notes:
EOF

notes=$(printf 'n%.0s' $(seq 1 600))
cat > tmp/in_long.txt <<EOF
name: Jo
email: jo@x.co
company: A
employees: 5
notes: $notes
EOF

EXP_OK=$'STATUS: ACCEPTED\n'
EXP_BAD=$'STATUS: REJECTED\nname: required\nemail: invalid\nemployees: out of range\n'
EXP_EMP=$'STATUS: REJECTED\nemployees: invalid\n'
EXP_LONG=$'STATUS: REJECTED\ncompany: too short\nnotes: too long\n'

run() {
  local label="$1" infile="$2" expected="$3"
  local out="tmp/out_$label"
  rm -rf "$out"
  if ! "$BIN" "$infile" "$out" > "tmp/stdout_$label" 2> "tmp/stderr_$label"; then
    cat "tmp/stderr_$label"
    fail "$label: binary exited nonzero"
  fi
  [ -f "$out/report.txt" ] || fail "$label: report.txt missing"
  if ! diff -u <(printf '%s' "$expected") "$out/report.txt" > "tmp/diff_$label"; then
    cat "tmp/diff_$label"
    fail "$label: report.txt mismatch"
  fi
  local want_status
  want_status=$(printf '%s' "$expected" | head -n1 | sed 's/^STATUS: //')
  [ "$(cat "tmp/stdout_$label")" = "$want_status" ] || fail "$label: stdout mismatch"
}

run ok  tmp/in_ok.txt   "$EXP_OK"
run bad tmp/in_bad.txt  "$EXP_BAD"
run emp tmp/in_emp.txt  "$EXP_EMP"
run lng tmp/in_long.txt "$EXP_LONG"

if "$BIN" tmp/no_such_file.txt tmp/out_missing >/dev/null 2>&1; then
  fail "missing input file should exit nonzero"
fi

echo "ALL CHECKS PASSED"

