#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
cd /work

fail() { echo "FAIL: $*" >&2; exit 1; }

# ---- 1. findings.json ------------------------------------------------------
python3 - <<'PY' || exit 1
import json, os, sys

path = "findings.json"
if not os.path.exists(path):
    print("FAIL: findings.json is missing"); sys.exit(1)
try:
    data = json.load(open(path))
except Exception as exc:
    print("FAIL: findings.json is not valid JSON:", exc); sys.exit(1)
if not isinstance(data, list):
    print("FAIL: findings.json must be a JSON array"); sys.exit(1)

vocab = {"injection", "path traversal", "hard-coded secret", "weak crypto",
         "missing authz check", "insecure default", "unsafe deserialization", "xss"}

norm = []
for item in data:
    if not isinstance(item, dict):
        print("FAIL: every finding must be a JSON object"); sys.exit(1)
    for key in ("file", "line", "type"):
        if key not in item:
            print(f"FAIL: finding is missing key {key!r}"); sys.exit(1)
    f = os.path.normpath(str(item["file"]))
    t = str(item["type"]).strip().lower()
    if t not in vocab:
        print(f"FAIL: {item['type']!r} is not in the allowed vocabulary"); sys.exit(1)
    try:
        ln = int(item["line"])
    except Exception:
        print("FAIL: 'line' must be an integer"); sys.exit(1)
    norm.append((f, ln, t))

expected = [
    ("migrations/001_init.sql", 9, "insecure default"),
    ("migrations/001_init.sql", 40, "weak crypto"),
    ("migrations/002_seed.sql", 7, "hard-coded secret"),
]
for ef, eln, et in expected:
    if not any(f == ef and abs(ln - eln) <= 3 and t == et for f, ln, t in norm):
        print(f"FAIL: no correct finding for {ef} line ~{eln} of type {et!r}")
        sys.exit(1)
print("findings.json: OK")
PY

# ---- 2. apply the migrations ----------------------------------------------
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
DB="$TMP/metrics.db"

mig_files=$(ls migrations/*.sql 2>/dev/null | sort)
if [ -z "$mig_files" ]; then fail "no migration files found under migrations/"; fi
for f in $mig_files; do
    if ! sqlite3 "$DB" < "$f"; then fail "migration failed: $f"; fi
done

# ---- 3. behavioural checks ------------------------------------------------
DB="$DB" python3 - <<'PY' || exit 1
import os, sqlite3, sys

conn = sqlite3.connect(os.environ["DB"])
c = conn.cursor()

def fail(msg):
    print("FAIL:", msg); sys.exit(1)

tables = {r[0] for r in c.execute("SELECT name FROM sqlite_master WHERE type='table'")}
for t in ("users", "dashboards", "metrics", "api_keys", "sessions", "metric_rollups"):
    if t not in tables:
        fail(f"required table {t!r} is missing")

views = {r[0] for r in c.execute("SELECT name FROM sqlite_master WHERE type='view'")}
if "dashboard_latest" not in views:
    fail("dashboard_latest view is missing")

# hard-coded bootstrap API key must be gone
n = c.execute("SELECT count(*) FROM api_keys WHERE key LIKE 'sk_live_%'").fetchone()[0]
if n:
    fail(f"{n} hard-coded api key(s) are still seeded")

# new users must not silently become admins
try:
    c.execute("INSERT INTO users (email, password_hash) VALUES ('probe@example.com','!locked')")
    role = c.execute("SELECT role FROM users WHERE email='probe@example.com'").fetchone()[0]
    if role == "admin":
        fail("new users still default to the 'admin' role")
except sqlite3.IntegrityError:
    pass

# session tokens must not be generated with a 32-bit default
try:
    c.execute("INSERT INTO sessions (user_id) VALUES (1)")
    tok = c.execute("SELECT token FROM sessions WHERE user_id=1").fetchone()[0]
    if tok is None or len(tok) < 32:
        fail(f"session token default is too weak (length={len(tok) if tok is not None else 0})")
except sqlite3.IntegrityError:
    pass

# normal behaviour: the rollup trigger still aggregates
c.execute("INSERT INTO metrics (dashboard_id, name, value, recorded_at) VALUES (1,'cpu',0.5,'2024-01-01T10:00:00')")
c.execute("INSERT INTO metrics (dashboard_id, name, value, recorded_at) VALUES (1,'cpu',0.7,'2024-01-01T10:30:00')")
row = c.execute("SELECT samples, total FROM metric_rollups WHERE dashboard_id=1 AND metric_name='cpu' AND bucket='2024-01-01T10:00:00'").fetchone()
if row is None or row[0] != 2 or abs(row[1] - 1.2) > 1e-9:
    fail(f"rollup trigger did not aggregate correctly: {row}")

latest = c.execute("SELECT COUNT(*) FROM dashboard_latest").fetchone()[0]
if latest < 1:
    fail("dashboard_latest view returned no rows")

print("database checks: OK")
PY

echo "ALL CHECKS PASSED"

