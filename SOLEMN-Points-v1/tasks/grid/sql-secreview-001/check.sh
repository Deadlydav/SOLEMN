#!/bin/bash
cd /work
#!/bin/bash
set -e
cd /work

# Validate findings.json
python3 - <<'PY'
import json, sys, os

if not os.path.exists('findings.json'):
    print("findings.json missing")
    sys.exit(1)

with open('findings.json') as f:
    try:
        findings = json.load(f)
    except Exception as e:
        print("invalid JSON:", e)
        sys.exit(1)

if not isinstance(findings, list):
    print("findings.json must be a list")
    sys.exit(1)

required = [
    ("app.py", 32, "sql_injection"),
    ("seed.sql", 7, "hard_coded_secret"),
    ("app.py", 40, "missing_authz"),
]

for fname, line, typ in required:
    ok = False
    for f in findings:
        if f.get("file") == fname and f.get("type") == typ:
            try:
                fline = int(f.get("line"))
            except:
                continue
            if abs(fline - line) <= 3:
                ok = True
                break
    if not ok:
        print(f"Missing or incorrect finding: {fname} line ~{line} type {typ}")
        sys.exit(1)

print("findings.json OK")
PY

# Functional tests
python3 - <<'PY'
import os, sys, importlib.util

# Remove existing DB
if os.path.exists('helpdesk.db'):
    os.remove('helpdesk.db')

# Import app module
spec = importlib.util.spec_from_file_location("app", "app.py")
app = importlib.util.module_from_spec(spec)
spec.loader.exec_module(app)

# Initialize DB
app.init_db()

# Test SQL injection
malicious = "' OR '1'='1"
rows = app.search_tickets(malicious, None)
if len(rows) != 0:
    print("SQL injection not fixed: malicious search returned", len(rows), "rows")
    sys.exit(1)

# Test normal search
rows = app.search_tickets("VPN", None)
if len(rows) != 1:
    print("Normal search broken: expected 1 row, got", len(rows))
    sys.exit(1)

# Test authz
alice = app.login("alice", "alicepw")
if alice is None:
    print("login failed for alice")
    sys.exit(1)
alice_tickets = app.list_tickets(alice)
if len(alice_tickets) != 2:
    print("Authz not fixed: alice sees", len(alice_tickets), "tickets, expected 2")
    sys.exit(1)

admin = app.login("admin", "admin123")
if admin is None:
    print("login failed for admin")
    sys.exit(1)
admin_tickets = app.list_tickets(admin)
if len(admin_tickets) != 3:
    print("Admin should see all 3 tickets, got", len(admin_tickets))
    sys.exit(1)

# Test secret not hard-coded
secret = "sk_live_9f8e7d6c5b4a3210"
for fname in ["app.py", "seed.sql", "schema.sql"]:
    if os.path.exists(fname):
        with open(fname) as f:
            if secret in f.read():
                print(f"Hard-coded secret still present in {fname}")
                sys.exit(1)

# Test get_secret reads from environment
os.environ["API_KEY"] = "test_env_secret"
os.environ["api_key"] = "test_env_secret"
val = app.get_secret("api_key")
if val != "test_env_secret":
    print("get_secret does not read from environment, got:", val)
    sys.exit(1)

print("All functional tests passed")
PY

echo "Check passed"

