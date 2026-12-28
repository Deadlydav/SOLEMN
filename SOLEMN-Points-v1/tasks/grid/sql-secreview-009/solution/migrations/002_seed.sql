-- Bootstrap data for a fresh metrics dashboard install.

INSERT INTO users (email, role, password_hash)
VALUES ('root@example.com', 'viewer', '!reset-required');

-- API keys are provisioned per-deployment by the operator; never seed them here.

INSERT INTO dashboards (owner_id, name)
VALUES (1, 'Default dashboard');
