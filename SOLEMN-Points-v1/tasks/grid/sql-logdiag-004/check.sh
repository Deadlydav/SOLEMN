#!/bin/bash
cd /work
#!/bin/bash
set -e

# Clean up any previous test database
rm -f check.db

# Create the test database with the expected schema and seed
sqlite3 check.db <<'SQL'
PRAGMA foreign_keys = ON;

CREATE TABLE drones (
    id INTEGER PRIMARY KEY,
    model TEXT NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('available', 'in_mission', 'maintenance'))
);

CREATE TABLE pilots (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL
);

CREATE TABLE jobs (
    id INTEGER PRIMARY KEY,
    site TEXT NOT NULL,
    drone_id INTEGER NOT NULL REFERENCES drones(id),
    pilot_id INTEGER NOT NULL REFERENCES pilots(id),
    status TEXT NOT NULL CHECK (status IN ('queued', 'flying', 'processing', 'completed', 'cancelled')),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE flight_logs (
    id INTEGER PRIMARY KEY,
    job_id INTEGER NOT NULL REFERENCES jobs(id),
    drone_id INTEGER NOT NULL REFERENCES drones(id),
    altitude_m REAL NOT NULL CHECK (altitude_m > 0),
    logged_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO drones (id, model, status) VALUES
(1, 'DJI Mavic 3', 'in_mission'),
(2, 'DJI Phantom 4', 'in_mission'),
(3, 'Autel EVO II', 'in_mission');

INSERT INTO pilots (id, name) VALUES
(1, 'Alice Johnson'),
(2, 'Bob Smith');

INSERT INTO jobs (id, site, drone_id, pilot_id, status) VALUES
(1, 'North Ridge', 1, 1, 'queued'),
(2, 'South Valley', 2, 1, 'queued'),
(3, 'East Lake', 3, 2, 'queued');
SQL

# Run the processor
python3 process_jobs.py check.db

# Verify the database state
python3 - <<'PY'
import sqlite3, sys

conn = sqlite3.connect('check.db')
cur = conn.cursor()

# All jobs completed
jobs = cur.execute("SELECT id, status FROM jobs").fetchall()
for jid, status in jobs:
    if status != 'completed':
        print(f"Job {jid} has status {status}, expected completed", file=sys.stderr)
        sys.exit(1)

# All drones available
drones = cur.execute("SELECT id, status FROM drones").fetchall()
for did, status in drones:
    if status != 'available':
        print(f"Drone {did} has status {status}, expected available", file=sys.stderr)
        sys.exit(1)

# Flight logs have positive altitude
logs = cur.execute("SELECT job_id, drone_id, altitude_m FROM flight_logs").fetchall()
if len(logs) != 3:
    print(f"Expected 3 flight logs, got {len(logs)}", file=sys.stderr)
    sys.exit(1)
for jid, did, alt in logs:
    if alt <= 0:
        print(f"Flight log for job {jid} has altitude {alt}, expected > 0", file=sys.stderr)
        sys.exit(1)

conn.close()
PY

# Check diagnosis.json
if [ ! -f diagnosis.json ]; then
    echo "diagnosis.json not found" >&2
    exit 1
fi

python3 - <<'PY'
import json, sys
with open('diagnosis.json') as f:
    d = json.load(f)
if d.get('root_cause') != 'check_constraint_violation':
    print(f"root_cause is {d.get('root_cause')}, expected check_constraint_violation", file=sys.stderr)
    sys.exit(1)
if d.get('file') != 'process_jobs.py':
    print(f"file is {d.get('file')}, expected process_jobs.py", file=sys.stderr)
    sys.exit(1)
PY

echo "All checks passed"

