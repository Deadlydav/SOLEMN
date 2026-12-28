#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
DB="$WORK/inventory.db"

python3 migrate.py --db "$DB" --target 1 >/dev/null
sqlite3 "$DB" < seeds/devices.sql
python3 migrate.py --db "$DB" >/dev/null

python3 - "$DB" <<'PY'
import sqlite3
import sys

db = sqlite3.connect(sys.argv[1])
db.execute('PRAGMA foreign_keys=ON')


def q(sql, *params):
    return db.execute(sql, params).fetchall()


fails = []

if q('SELECT COUNT(*) FROM devices')[0][0] != 5:
    fails.append('devices rows lost after migration 002')
if q('SELECT COUNT(*) FROM interfaces')[0][0] != 12:
    fails.append('interfaces rows lost after migration 002')

got = q('SELECT hostname, mgmt_ip, device_type, site, status FROM devices WHERE id = 5')
if got != [('lb-01', '10.0.3.1', 'loadbalancer', None, 'active')]:
    fails.append('device 5 not preserved: %r' % (got,))

if not q("SELECT name FROM sqlite_master WHERE type='index' AND name='idx_devices_site'"):
    fails.append('idx_devices_site was not recreated')

if not q("SELECT name FROM sqlite_master WHERE type='trigger' AND name='trg_devices_touch'"):
    fails.append('trg_devices_touch was not recreated')

if q('SELECT COUNT(*) FROM audit_log')[0][0] != 0:
    fails.append('audit_log should be empty before any update')

db.execute("UPDATE devices SET site = 'rotterdam' WHERE id = 1")
db.commit()
if q("SELECT COUNT(*) FROM audit_log WHERE entity = 'device' AND entity_id = 1")[0][0] != 1:
    fails.append('audit trigger did not fire on device update')

checks = [
    ("INSERT INTO devices (hostname, mgmt_ip, device_type) VALUES ('bad1', '1.1.1.1', 'hub')", 'device_type CHECK'),
    ("INSERT INTO devices (hostname, mgmt_ip, device_type, status) VALUES ('bad2', '1.1.1.2', 'router', 'broken')", 'status CHECK'),
    ("INSERT INTO interfaces (device_id, name) VALUES (999, 'xe-9/9/9')", 'foreign key enforcement'),
]
for stmt, label in checks:
    try:
        db.execute(stmt)
    except sqlite3.IntegrityError:
        db.rollback()
    else:
        db.rollback()
        fails.append('%s not enforced' % label)

versions = [row[0] for row in q('SELECT version FROM schema_migrations ORDER BY version')]
if versions != [1, 2]:
    fails.append('schema_migrations wrong: %r' % (versions,))

if fails:
    print('FAIL')
    for f in fails:
        print(' - ' + f)
    sys.exit(1)
print('OK')
PY

