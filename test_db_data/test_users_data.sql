CREATE EXTENSION IF NOT EXISTS pgcrypto;

BEGIN;

INSERT INTO timecafeschema.users
    (user_login, user_password_hash, user_is_active, user_employee_id, user_role_id)
SELECT v.login,
       crypt(v.raw_password, gen_salt('bf')),
       v.is_active,
       e.employee_id,
       r.role_id
FROM (VALUES
    ('a.ivanova',   'ChangeMe_1!', true, 'Иванова',  'Анна',      'Сергеевна',  'Сотрудник'),
    ('i.petrov',    'ChangeMe_2!', true, 'Петров',   'Иван',      'Алексеевич', 'Сотрудник'),
    ('m.sidorova',  'ChangeMe_3!', true, 'Сидорова', 'Мария',     'Викторовна', 'Администратор'),
    ('d.kuznetsov', 'ChangeMe_4!', true, 'Кузнецов', 'Дмитрий',   'Олегович',   'Менеджер'),
    ('o.smirnova',  'ChangeMe_5!', true, 'Смирнова', 'Ольга',      NULL,        'Сотрудник'),
    ('a.volkov',    'ChangeMe_6!', true, 'Волков',   'Алексей',   'Михайлович', 'Менеджер'),
    ('e.fedorova',  'ChangeMe_7!', true, 'Федорова', 'Екатерина', 'Андреевна',  'Администратор'),
    ('s.morozov',   'ChangeMe_8!', true, 'Морозов',  'Сергей',     NULL,        'Сотрудник'),
    ('a.lebedev',   'ChangeMe_9!', true, 'Лебедев',  'Андрей',    'Петрович',   'Сотрудник')
) AS v(login, raw_password, is_active, surname, name, patronymic, role_name)
JOIN timecafeschema.employees e
    ON  e.employee_surname    = v.surname
    AND e.employee_name       = v.name
    AND e.employee_patronymic IS NOT DISTINCT FROM v.patronymic
JOIN timecafeschema.roles r
    ON r.role_name = v.role_name
ON CONFLICT (user_login) DO NOTHING;

COMMIT;