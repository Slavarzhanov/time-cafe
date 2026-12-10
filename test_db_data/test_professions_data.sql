BEGIN;
INSERT INTO timecafeschema.professions (profession_name)
VALUES
    ('Администратор'),
    ('Старший КМ'),
    ('Старий Хостес'),
    ('Хостес'),
    ('КМ')

ON CONFLICT (profession_name) DO NOTHING;
COMMIT;