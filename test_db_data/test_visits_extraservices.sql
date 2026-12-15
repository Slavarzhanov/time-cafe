BEGIN;

INSERT INTO timecafeschema.visits_extraservices
    (visit_extraservice_visit, visit_extraservice_extraservice,
     visit_extraservice_quantity, visit_extraservice_price_at_adding_moment,
     visit_extraservice_employee)
VALUES
    -- Визит №1 (Иванов Иван, 16.12 18:05–19:55, смена №1):
    -- настольная игра x1 + безлимитные напитки x1
    (1,
     (SELECT extraservice_id FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Аренда настольной игры'),
     1,
     (SELECT extraservice_price FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Аренда настольной игры'),
     (SELECT employee_id FROM timecafeschema.employees
       WHERE employee_surname = 'Иванова' AND employee_name = 'Анна'
         AND employee_patronymic = 'Сергеевна')),

    (1,
     (SELECT extraservice_id FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Безлимитные напитки'),
     2,
     (SELECT extraservice_price FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Безлимитные напитки'),
     (SELECT employee_id FROM timecafeschema.employees
       WHERE employee_surname = 'Иванова' AND employee_name = 'Анна'
         AND employee_patronymic = 'Сергеевна')),

    -- Визит №2 (без брони, днём 16.12, смена №1): PlayStation 5 x1
    (2,
     (SELECT extraservice_id FROM timecafeschema.extraservices
       WHERE extraservice_name = 'PlayStation 5'),
     1,
     (SELECT extraservice_price FROM timecafeschema.extraservices
       WHERE extraservice_name = 'PlayStation 5'),
     (SELECT employee_id FROM timecafeschema.employees
       WHERE employee_surname = 'Петров' AND employee_name = 'Иван'
         AND employee_patronymic = 'Алексеевич')),

    -- Визит №3 (ночной 16.12, смена №2): караоке x1 + плед x1
    (3,
     (SELECT extraservice_id FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Караоке'),
     1,
     (SELECT extraservice_price FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Караоке'),
     (SELECT employee_id FROM timecafeschema.employees
       WHERE employee_surname = 'Сидорова' AND employee_name = 'Мария'
         AND employee_patronymic = 'Викторовна')),

    (3,
     (SELECT extraservice_id FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Плед'),
     1,
     (SELECT extraservice_price FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Плед'),
     (SELECT employee_id FROM timecafeschema.employees
       WHERE employee_surname = 'Петров' AND employee_name = 'Иван'
         AND employee_patronymic = 'Алексеевич')),

    -- Визит №4 (сотрудник, 50%, ночной 17.12, смена №2):
    -- настольный футбол x1
    (4,
     (SELECT extraservice_id FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Настольный футбол'),
     1,
     (SELECT extraservice_price FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Настольный футбол'),
     (SELECT employee_id FROM timecafeschema.employees
       WHERE employee_surname = 'Сидорова' AND employee_name = 'Мария'
         AND employee_patronymic = 'Викторовна')),

    -- Визит №5 (ОТКРЫТЫЙ визит на открытой смене №3, VIP 17.12 12:10 → NULL):
    -- PlayStation 5 x1 + праздничный пакет x1 (услуги пробиваются на идущую смену)
    (5,
     (SELECT extraservice_id FROM timecafeschema.extraservices
       WHERE extraservice_name = 'PlayStation 5'),
     1,
     (SELECT extraservice_price FROM timecafeschema.extraservices
       WHERE extraservice_name = 'PlayStation 5'),
     (SELECT employee_id FROM timecafeschema.employees
       WHERE employee_surname = 'Сидорова' AND employee_name = 'Мария'
         AND employee_patronymic = 'Викторовна')),

    (5,
     (SELECT extraservice_id FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Праздничный пакет'),
     1,
     (SELECT extraservice_price FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Праздничный пакет'),
     (SELECT employee_id FROM timecafeschema.employees
       WHERE employee_surname = 'Сидорова' AND employee_name = 'Мария'
         AND employee_patronymic = 'Викторовна')),

    -- Визит №5: дополнительный час x2 (продление)
    (5,
     (SELECT extraservice_id FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Дополнительный час'),
     2,
     (SELECT extraservice_price FROM timecafeschema.extraservices
       WHERE extraservice_name = 'Дополнительный час'),
     (SELECT employee_id FROM timecafeschema.employees
       WHERE employee_surname = 'Сидорова' AND employee_name = 'Мария'
         AND employee_patronymic = 'Викторовна'));

COMMIT;