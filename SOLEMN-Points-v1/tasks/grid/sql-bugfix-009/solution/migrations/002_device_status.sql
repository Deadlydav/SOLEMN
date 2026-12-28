-- 002_device_status.sql
-- Adds a lifecycle status column and constrains device_type values.
-- SQLite cannot add a CHECK constraint in place, so the table is rebuilt.
-- Foreign keys must be switched off before the transaction starts: dropping
-- the old table while they are on cascade-deletes every child interface row.
PRAGMA foreign_keys=OFF;

BEGIN;

CREATE TABLE devices_new (
    id          INTEGER PRIMARY KEY,
    hostname    TEXT NOT NULL UNIQUE,
    mgmt_ip     TEXT NOT NULL,
    device_type TEXT NOT NULL CHECK (device_type IN ('router', 'switch', 'firewall', 'loadbalancer')),
    site        TEXT,
    status      TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'maintenance', 'retired'))
);

INSERT INTO devices_new (id, hostname, mgmt_ip, device_type, site, status)
    SELECT id, hostname, mgmt_ip, device_type, site, 'active' FROM devices;

DROP TABLE devices;

ALTER TABLE devices_new RENAME TO devices;

CREATE INDEX idx_devices_site ON devices (site);

CREATE TRIGGER trg_devices_touch
AFTER UPDATE ON devices
BEGIN
    INSERT INTO audit_log (entity, entity_id, action, at)
    VALUES ('device', NEW.id, 'update', datetime('now'));
END;

COMMIT;

PRAGMA foreign_keys=ON;
