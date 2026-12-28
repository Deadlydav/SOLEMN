#!/bin/bash
set -e
cd /work
python3 -m pytest -q
! grep -rn "fetch_json" --include=*.py .
grep -rhn "get_json(" app | grep -v "timeout=" && exit 1 || true
