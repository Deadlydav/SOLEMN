#!/bin/bash
set -e
cd /work
python3 - <<'EOF'
import csv
rows = list(csv.DictReader(open("eol.csv")))
assert list(rows[0].keys()) == ["site","rack","host","type","eol"], rows[0].keys()
assert [r["host"] for r in rows] == ['amo-0-1', 'amo-1-1', 'amo-1-2', 'laS-0-0', 'laS-0-2', 'laS-0-3', 'laS-0-4', 'laS-0-5', 'laS-0-6', 'laS-0-7', 'laS-0-8', 'laS-1-0', 'laS-1-3', 'laS-1-4', 'laS-2-0', 'laS-2-2', 'laS-3-0', 'laS-3-1', 'laS-3-2', 'laS-3-3', 'mal-0-0', 'mal-0-1', 'mal-0-3', 'mal-1-2', 'mal-1-3', 'mal-1-7', 'mal-3-1', 'mal-3-7', 'rou-0-1', 'rou-0-2', 'rou-1-0', 'rou-1-2', 'val-0-0', 'val-0-1', 'val-1-0', 'val-1-2', 'val-1-3', 'val-1-4', 'val-3-2', 'val-3-4'], [r["host"] for r in rows][:5]
EOF
