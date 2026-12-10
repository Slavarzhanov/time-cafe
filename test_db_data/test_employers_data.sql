BEGIN;
INSERT INTO timecafeschema.employees
    (employee_surname, employee_name, employee_patronymic, employee_profession)
VALUES
    ('Иванова',  'Анна',       'Сергеевна',   (SELECT profession_id FROM timecafeschema.professions WHERE profession_name = 'Хостес')),
    ('Петров',   'Иван',       'Алексеевич',  (SELECT profession_id FROM timecafeschema.professions WHERE profession_name = 'КМ')),
    ('Сидорова', 'Мария',      'Викторовна',  (SELECT profession_id FROM timecafeschema.professions WHERE profession_name = 'Администратор')),
    ('Кузнецов', 'Дмитрий',    'Олегович',    (SELECT profession_id FROM timecafeschema.professions WHERE profession_name = 'Старший КМ')),
    ('Смирнова', 'Ольга',      NULL,          (SELECT profession_id FROM timecafeschema.professions WHERE profession_name = 'КМ')),
    ('Волков',   'Алексей',    'Михайлович',  (SELECT profession_id FROM timecafeschema.professions WHERE profession_name = 'Старший Хостес')),
    ('Федорова', 'Екатерина',  'Андреевна',   (SELECT profession_id FROM timecafeschema.professions WHERE profession_name = 'Администратор')),
    ('Морозов',  'Сергей',     NULL,          (SELECT profession_id FROM timecafeschema.professions WHERE profession_name = 'КМ')),
    ('Лебедев',  'Андрей',     'Петрович',    (SELECT profession_id FROM timecafeschema.professions WHERE profession_name = 'Хостес'));
COMMIT;