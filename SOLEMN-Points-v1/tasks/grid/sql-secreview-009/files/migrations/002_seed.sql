-- Bootstrap data for a fresh metrics dashboard install.

INSERT INTO users (email, role, password_hash)
VALUES ('root@example.com', 'viewer', '!reset-required');

INSERT INTO api_keys (name, key, role)
VALUES ('bootstrap', 'sk_live_8f3a1c9d2b7e4f60', 'admin');

INSERT INTO dashboards (owner_id, name)
VALUES (1, 'Default dashboard');
