BEGIN;

INSERT INTO timecafeschema.shifts
    (shift_start, shift_end, shift_start_employee, shift_end_employee)
VALUES
    -- закрытая дневная: Иванова -> Петров
    ('2026-12-16 11:00+03', '2026-12-16 18:30+03',
        (SELECT employee_id FROM timecafeschema.employees
          WHERE employee_surname = 'Иванова' AND employee_name = 'Анна'
            AND employee_patronymic = 'Сергеевна'),
        (SELECT employee_id FROM timecafeschema.employees
          WHERE employee_surname = 'Петров' AND employee_name = 'Иван'
            AND employee_patronymic = 'Алексеевич')),

    -- закрытая ночная: Петров -> Сидорова
    ('2026-12-16 18:30+03', '2026-12-17 01:00+03',
        (SELECT employee_id FROM timecafeschema.employees
          WHERE employee_surname = 'Петров' AND employee_name = 'Иван'
            AND employee_patronymic = 'Алексеевич'),
        (SELECT employee_id FROM timecafeschema.employees
          WHERE employee_surname = 'Сидорова' AND employee_name = 'Мария'
            AND employee_patronymic = 'Викторовна')),

    -- ОТКРЫТАЯ смена: end = NULL, end_employee = NULL
    ('2026-12-17 11:00+03', NULL,
        (SELECT employee_id FROM timecafeschema.employees
          WHERE employee_surname = 'Сидорова' AND employee_name = 'Мария'
            AND employee_patronymic = 'Викторовна'),
        NULL);

COMMIT;