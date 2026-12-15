BEGIN;

INSERT INTO timecafeschema.reservations
    (reservation_client_name, reservation_client_phone,
     reservation_room, reservation_start, reservation_end,
     reservation_employee_accept)
VALUES
    ('Иванов Иван',      '+79001112233',
        (SELECT room_id FROM timecafeschema.rooms WHERE room_name = 'Стандарт'),
        '2026-12-16 18:00+03', '2026-12-16 20:00+03',
        (SELECT employee_id FROM timecafeschema.employees
          WHERE employee_surname = 'Иванова' AND employee_name = 'Анна'
            AND employee_patronymic = 'Сергеевна')),

    ('Петрова Анна',     '+79004445566',
        (SELECT room_id FROM timecafeschema.rooms WHERE room_name = 'Комфорт'),
        '2026-12-16 19:00+03', '2026-12-16 22:00+03',
        (SELECT employee_id FROM timecafeschema.employees
          WHERE employee_surname = 'Петров' AND employee_name = 'Иван'
            AND employee_patronymic = 'Алексеевич')),

    ('Сидоров Пётр',     '+79007778899',
        (SELECT room_id FROM timecafeschema.rooms WHERE room_name = 'VIP'),
        '2026-12-17 12:00+03', '2026-12-17 18:00+03',
        (SELECT employee_id FROM timecafeschema.employees
          WHERE employee_surname = 'Сидорова' AND employee_name = 'Мария'
            AND employee_patronymic = 'Викторовна')),

    ('Кузнецова Мария',  '+79002223344',
        (SELECT room_id FROM timecafeschema.rooms WHERE room_name = 'Компания'),
        '2026-12-17 20:00+03', '2026-12-17 23:30+03',
        (SELECT employee_id FROM timecafeschema.employees
          WHERE employee_surname = 'Кузнецов' AND employee_name = 'Дмитрий'
            AND employee_patronymic = 'Олегович')),

    -- «открытая» бронь: end = NULL, сотрудник ещё не принял
    ('Смирнов Олег',     '+79005556677',
        (SELECT room_id FROM timecafeschema.rooms WHERE room_name = 'Стандарт'),
        '2026-12-18 10:00+03', NULL,
        NULL),

    -- сотрудник без отчества: матчим только по фамилии + имени
    ('Волкова Дарья',    '+79008889900',
        (SELECT room_id FROM timecafeschema.rooms WHERE room_name = 'Комфорт'),
        '2026-12-18 15:00+03', '2026-12-18 17:00+03',
        (SELECT employee_id FROM timecafeschema.employees
          WHERE employee_surname = 'Смирнова' AND employee_name = 'Ольга'));

COMMIT;