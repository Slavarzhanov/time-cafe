BEGIN;
INSERT INTO timecafeschema.roles (role_name)
VALUES
    ('Администратор'),
    ('Менеджер'),
    ('Сотрудник')
ON CONFLICT (role_name) DO NOTHING;
COMMIT;