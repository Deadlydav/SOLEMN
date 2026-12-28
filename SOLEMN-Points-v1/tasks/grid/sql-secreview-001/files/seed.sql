INSERT INTO users (username, password_hash, role, is_admin) VALUES
('admin', 'admin123', 'admin', 1),
('alice', 'alicepw', 'agent', 0),
('bob', 'bobpw', 'agent', 0);

INSERT INTO settings (key, value) VALUES
('api_key', 'sk_live_9f8e7d6c5b4a3210');

INSERT INTO tickets (title, description, status, priority, requester_id, assignee_id) VALUES
('VPN not working', 'Cannot connect to VPN from home', 'open', 2, 2, 1),
('Email quota exceeded', 'Mailbox full', 'open', 3, 3, 1),
('Printer jam', 'Printer on 3rd floor jammed', 'closed', 1, 2, 2);
