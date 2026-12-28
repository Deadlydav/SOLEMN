-- Backup reporting: job health, target capacity, rotation backlog.
-- Run with: sqlite3 -list -noheader backups.db < report.sql

.mode list
.headers off

-- 1. Per-job health summary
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

-- 2. Per-target capacity usage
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

-- 3. Jobs that are behind their retention window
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
