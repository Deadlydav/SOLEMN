-- Backup reporting: job health, target capacity, rotation backlog.
-- Run with: sqlite3 -list -noheader backups.db < report.sql

.mode list
.headers off

-- 1. Per-job health summary
SELECT job_name,
       target_name,
       run_count,
       success_count,
       failed_count,
       total_size_mb,
       COALESCE(last_success_at, 'never')
FROM v_job_run_summary
ORDER BY job_id;

-- 2. Per-target capacity usage
SELECT target_name,
       COUNT(*),
       SUM(total_size_mb),
       target_capacity_mb,
       ROUND(100.0 * SUM(total_size_mb) / target_capacity_mb, 1)
FROM v_job_run_summary
GROUP BY target_name, target_capacity_mb
ORDER BY target_name;

-- 3. Jobs that are behind their retention window
SELECT job_name,
       retention_days,
       last_success_at
FROM v_stale_jobs
ORDER BY job_name;
