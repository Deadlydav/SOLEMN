-- 001_init.sql: initial network device inventory schema.
BEGIN;

CREATE TABLE devices (
    id          INTEGER PRIMARY KEY,
    hostname    TEXT NOT NULL UNIQUE,
    mgmt_ip     TEXT NOT NULL,
    device_type TEXT NOT NULL,
    site        TEXT
);

CREATE INDEX idx_devices_site ON devices (site);

CREATE TABLE interfaces (
    id         INTEGER PRIMARY KEY,
    device_id  INTEGER NOT NULL REFERENCES devices (id) ON DELETE CASCADE,
    name       TEXT NOT NULL,
    speed_mbps INTEGER,
    UNIQUE (device_id, name)
);

CREATE INDEX idx_interfaces_device ON interfaces (device_id);

CREATE TABLE audit_log (
    id        INTEGER PRIMARY KEY,
    entity    TEXT NOT NULL,
    entity_id INTEGER NOT NULL,
    action    TEXT NOT NULL,
    at        TEXT NOT NULL
);

CREATE TRIGGER trg_devices_touch
AFTER UPDATE ON devices
BEGIN
    INSERT INTO audit_log (entity, entity_id, action, at)
    VALUES ('device', NEW.id, 'update', datetime('now'));
END;

COMMIT;
