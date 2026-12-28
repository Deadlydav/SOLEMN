-- 002_device_status.sql
-- Adds a lifecycle status column and constrains device_type values.
-- SQLite cannot add a CHECK constraint in place, so the table is rebuilt.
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

COMMIT;
