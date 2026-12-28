#!/bin/bash
cd /work
set -euo pipefail
cd /work

python3 - <<'PY'
import json, os, sys

if not os.path.exists("findings.json"):
    print("FAIL: findings.json is missing")
    sys.exit(1)
try:
    data = json.load(open("findings.json"))
except Exception as exc:
    print("FAIL: findings.json is not valid JSON:", exc)
    sys.exit(1)
if not isinstance(data, list):
    print("FAIL: findings.json must be a JSON array")
    sys.exit(1)

ALLOWED = {"sql_injection", "missing_authz", "hardcoded_secret", "path_traversal",
           "weak_crypto", "insecure_default", "xss", "unsafe_deserialization"}
expected = [
    ("app/db.py", 15, "sql_injection"),
    ("app/api.py", 16, "missing_authz"),
    ("app/config.py", 5, "hardcoded_secret"),
]
for item in data:
    if not isinstance(item, dict):
        print("FAIL: every finding must be a JSON object")
        sys.exit(1)
    if item.get("type") not in ALLOWED:
        print("FAIL: unknown finding type:", item.get("type"))
        sys.exit(1)
    if not isinstance(item.get("line"), int):
        print("FAIL: finding line must be an integer")
        sys.exit(1)

for path, line, kind in expected:
    ok = any(i.get("file") == path and i.get("type") == kind
             and abs(i["line"] - line) <= 3 for i in data)
    if not ok:
        print(f"FAIL: no {kind} finding for {path} near line {line}")
        sys.exit(1)
print("findings.json OK")
PY

python3 - <<'PY'
import sqlite3, sys
sys.path.insert(0, "/work")

con = sqlite3.connect(":memory:")
con.executescript(open("schema.sql").read())
con.executescript("""
INSERT INTO users (id, email) VALUES (1, 'a@example.com'), (2, 'b@example.com');
INSERT INTO notes (id, owner_id, title, body) VALUES
  (1, 1, 'groceries', 'milk'),
  (2, 1, 'standup notes', 'x'),
  (3, 2, 'secret plan', 'y'),
  (4, 1, 'untagged note', 'z');
INSERT INTO tags (id, name) VALUES (1, 'home'), (2, 'work');
INSERT INTO note_tags (note_id, tag_id) VALUES (1, 1), (2, 2), (2, 1);
""")

import app.db as db
import app.api as api

assert db.search_notes(con, "groceries") == [(1, "groceries")], "normal search broken"

injected = db.search_notes(con, "' OR 1=1 --")
assert injected == [], f"SQL injection still possible: {injected}"
assert con.execute("SELECT COUNT(*) FROM notes").fetchone()[0] == 4

status, payload = api.get_note(con, 3, 1)
assert status == 404, f"note not scoped to its owner: {status} {payload}"

status, payload = api.get_note(con, 1, 1)
assert status == 200 and payload["title"] == "groceries", (status, payload)

status, _ = api.get_note(con, 999, 1)
assert status == 404, status

counts = db.notes_with_tag_counts(con, 1)
assert counts == [(2, "standup notes", 2), (1, "groceries", 1)], counts
assert db.notes_with_tag_counts(con, 2) == [], "inner join leaked other users"

left = db.notes_with_optional_tags(con, 1)
assert left == [(1, "groceries", "home"),
                (2, "standup notes", "home"),
                (2, "standup notes", "work"),
                (4, "untagged note", None)], left
print("behaviour OK")
PY

python3 - <<'PY'
import os, subprocess, sys

src = open("app/config.py").read()
for secret in ("notes-prod-8f3a91", "sk_live_5c1e7d9b2a4f6e8c"):
    assert secret not in src, f"hardcoded secret still present: {secret}"

env = dict(os.environ)
env["NOTES_DB_PASSWORD"] = "env-pw-123"
env["NOTES_API_SIGNING_KEY"] = "env-key-456"
proc = subprocess.run(
    [sys.executable, "-c",
     "import app.config as c; print(c.DB_PASSWORD); print(c.API_SIGNING_KEY)"],
    cwd="/work", env=env, capture_output=True, text=True)
assert proc.returncode == 0, proc.stderr
assert proc.stdout.split() == ["env-pw-123", "env-key-456"], proc.stdout
print("config OK")
PY

