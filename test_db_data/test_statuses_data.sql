BEGIN;
INSERT INTO timecafeschema.statuses (status_name)
VALUES
    ('открыт'),
    ('закрыт'),
    ('утерян')
ON CONFLICT (status_name) DO NOTHING;
COMMIT;