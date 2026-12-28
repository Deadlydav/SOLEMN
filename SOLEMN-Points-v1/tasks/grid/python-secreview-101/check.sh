#!/bin/bash
cd /work
set -euo pipefail
cd /work

python3 - <<'PY'
import json, os, sys

EXPECTED = [
    ("store.py", 13, "path_traversal"),
    ("store.py", 20, "unsafe_deserialization"),
    ("export.py", 10, "hardcoded_secret"),
]

path = os.path.join("/work", "findings.json")
if not os.path.exists(path):
    print("FAIL: findings.json not found")
    sys.exit(1)
try:
    findings = json.load(open(path, encoding="utf-8"))
except Exception as exc:
    print("FAIL: findings.json is not valid JSON:", exc)
    sys.exit(1)
if not isinstance(findings, list):
    print("FAIL: findings.json must be a JSON list")
    sys.exit(1)

missing = []
for fname, line, typ in EXPECTED:
    hit = False
    for item in findings:
        if not isinstance(item, dict):
            continue
        if os.path.basename(str(item.get("file", ""))) != fname:
            continue
        if item.get("type") != typ:
            continue
        try:
            ln = int(item.get("line"))
        except (TypeError, ValueError):
            continue
        if abs(ln - line) <= 3:
            hit = True
            break
    if not hit:
        missing.append((fname, line, typ))
if missing:
    print("FAIL: unreported weaknesses:", missing)
    sys.exit(1)
print("findings.json OK")
PY

python3 - <<'PY'
import hashlib, hmac, json, os, pickle, subprocess, sys

sys.path.insert(0, "/work")
os.chdir("/work")

failures = []


def check(cond, msg):
    if not cond:
        failures.append(msg)


import calendar_app.export as export
import calendar_app.recurrence as recurrence
import calendar_app.schedule as schedule
import calendar_app.store as store

DATA_DIR = store.DATA_DIR
os.makedirs(DATA_DIR, exist_ok=True)

EVENTS = [
    {"title": "Standup", "start": "2024-03-01", "freq": "DAILY", "count": 3},
    {"title": "Retro", "start": "2024-03-04", "freq": "WEEKLY", "count": 2},
]

store.save_events("team.json", EVENTS)
loaded = store.load_events("team.json")
check(loaded == EVENTS, "save/load round trip failed: %r" % (loaded,))
check(list(store.iter_events("team.json")) == EVENTS, "iter_events failed")

outside = os.path.normpath(os.path.join(DATA_DIR, "..", "outside.dat"))
with open(outside, "wb") as fh:
    pickle.dump([{"title": "Secret"}], fh)
try:
    leaked = store.load_events("../outside.dat")
    check(False, "path traversal not blocked, leaked %r" % (leaked,))
except Exception:
    pass

marker = "/work/pwned.marker"
if os.path.exists(marker):
    os.remove(marker)


class Evil:
    def __reduce__(self):
        return (os.system, ("touch %s" % marker,))


with open(os.path.join(DATA_DIR, "evil.pkl"), "wb") as fh:
    pickle.dump(Evil(), fh)
try:
    store.load_events("evil.pkl")
except Exception:
    pass
check(not os.path.exists(marker), "untrusted pickle payload was executed")

src = open("/work/calendar_app/export.py", encoding="utf-8").read()
check("s3cr3t-feed-key-2024" not in src, "feed signing key is still hard-coded")

os.environ.pop("FEED_SIGNING_KEY", None)
try:
    export.sign_feed("payload")
    check(False, "sign_feed signed without FEED_SIGNING_KEY")
except Exception:
    pass

os.environ["FEED_SIGNING_KEY"] = "unit-test-key"
sig = export.sign_feed("payload")
want = hmac.new(b"unit-test-key", b"payload", hashlib.sha256).hexdigest()
check(sig == want, "sign_feed signature mismatch: %r" % sig)

occ = list(recurrence.expand(EVENTS[0]))
check([o["date"] for o in occ] == ["2024-03-01", "2024-03-02", "2024-03-03"],
      "expand produced %r" % occ)
check(len(list(recurrence.expand(EVENTS[0], limit=2))) == 2, "expand ignored limit")

merged = list(schedule.agenda(["team.json"]))
dates = [o["date"] for o in merged]
check(dates == sorted(dates), "agenda not in date order: %r" % dates)
check(len(merged) == 5, "agenda produced %r" % merged)

ics = export.to_ics(EVENTS)
check(ics.startswith("BEGIN:VCALENDAR"), "ics header missing")
check("SUMMARY:Standup" in ics, "ics summary missing")
check(ics.rstrip().endswith("END:VCALENDAR"), "ics footer missing")

proc = subprocess.run([sys.executable, "main.py", "export", "team.json"],
                      cwd="/work", capture_output=True, text=True)
check(proc.returncode == 0 and "BEGIN:VCALENDAR" in proc.stdout,
      "CLI export failed: %r %r" % (proc.returncode, proc.stderr))

if failures:
    for f in failures:
        print("FAIL:", f)
    sys.exit(1)
print("behaviour OK")
PY

