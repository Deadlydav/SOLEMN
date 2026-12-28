#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

# ---------- 1. structural checks: the refactor must have happened ----------
[ -f views.sql ]  || fail "views.sql is missing"
[ -f report.sql ] || fail "report.sql is missing"

grep -q 'CREATE VIEW v_job_run_summary' views.sql || fail "views.sql must define v_job_run_summary"
grep -q 'CREATE VIEW v_stale_jobs'      views.sql || fail "views.sql must define v_stale_jobs"

if grep -Eiq 'left[[:space:]]+join' report.sql; then
  fail "report.sql still joins tables directly; the join logic belongs in views.sql"
fi
if grep -Eiq 'julianday' report.sql; then
  fail "report.sql still contains the retention date arithmetic"
fi

n_summary=$(grep -c 'v_job_run_summary' report.sql || true)
[ "$n_summary" -ge 2 ] || fail "report.sql must read v_job_run_summary in the per-job and per-target reports (found $n_summary)"

n_stale=$(grep -c 'v_stale_jobs' report.sql || true)
[ "$n_stale" -ge 1 ] || fail "report.sql must read v_stale_jobs for the retention report"

joins=$(grep -Eic 'left[[:space:]]+join[[:space:]]+backup_runs' *.sql | awk -F: '{s+=$NF} END {print s+0}')
[ "$joins" -eq 1 ] || fail "the job/run LEFT JOIN must appear exactly once project-wide, found $joins"

# ---------- 2. behaviour checks: identical report output ----------
TMP=$(mktemp -d)
DB="$TMP/backups.db"

sqlite3 "$DB" < schema.sql
sqlite3 "$DB" < views.sql

sqlite3 -list -noheader "$DB" < report.sql > "$TMP/actual.txt"

cat > "$TMP/expected.sql" <<'SQL'
SELECT j.name,
       t.name,
       COUNT(r.run_id),
       SUM(CASE WHEN r.status = 'success' THEN 1 ELSE 0 END),
       SUM(CASE WHEN r.status = 'failed'  THEN 1 ELSE 0 END),
       COALESCE(SUM(r.size_mb), 0),
       COALESCE(MAX(CASE WHEN r.status = 'success' THEN r.started_at END), 'never')
FROM backup_jobs j
JOIN storage_targets t ON t.target_id = j.target_id
LEFT JOIN backup_runs r ON r.job_id = j.job_id
GROUP BY j.job_id, j.name, t.name
ORDER BY j.job_id;

SELECT t.name,
       COUNT(DISTINCT j.job_id),
       COALESCE(SUM(r.size_mb), 0),
       t.capacity_mb,
       ROUND(100.0 * COALESCE(SUM(r.size_mb), 0) / t.capacity_mb, 1)
FROM storage_targets t
JOIN backup_jobs j ON j.target_id = t.target_id
LEFT JOIN backup_runs r ON r.job_id = j.job_id
GROUP BY t.target_id, t.name, t.capacity_mb
ORDER BY t.name;

SELECT j.name,
       j.retention_days,
       COALESCE(MAX(CASE WHEN r.status = 'success' THEN r.started_at END), 'never')
FROM backup_jobs j
JOIN storage_targets t ON t.target_id = j.target_id
LEFT JOIN backup_runs r ON r.job_id = j.job_id
GROUP BY j.job_id, j.name, j.retention_days
HAVING MAX(CASE WHEN r.status = 'success' THEN r.started_at END) IS NULL
    OR julianday('2024-06-01') - julianday(MAX(CASE WHEN r.status = 'success' THEN r.started_at END)) > j.retention_days + 7
ORDER BY j.name;
SQL

sqlite3 -list -noheader "$DB" < "$TMP/expected.sql" > "$TMP/expected.txt"

if ! diff -u "$TMP/expected.txt" "$TMP/actual.txt"; then
  fail "report.sql output no longer matches the original reports"
fi

rm -rf "$TMP"
echo "OK: refactor verified"

