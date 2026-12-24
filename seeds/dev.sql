-- Демонстрационные данные для разработки. Не является миграцией.
-- Запуск: make seed (требуется psql в PATH).
-- Схема: timecafeschema (модель 00002).
--
-- Пароль всех пользователей: admin123 (bcrypt, cost 10).
-- Хеш перегенерируется командой: go run ./cmd/hashpw -password admin123
--
-- Скрипт идемпотентен: повторный запуск не создаёт дублей.

BEGIN;

SET LOCAL search_path TO timecafeschema;

-- Сотрудники: учётная запись обязана ссылаться на сотрудника.
INSERT INTO employees (employee_surname, employee_name, employee_patronymic, employee_profession)
SELECT 'Администратов', 'Александр', 'Сергеевич',
       (SELECT profession_id FROM professions WHERE profession_name = 'Управляющий')
WHERE NOT EXISTS (
    SELECT 1 FROM employees
    WHERE employee_surname = 'Администратов' AND employee_name = 'Александр'
);

INSERT INTO employees (employee_surname, employee_name, employee_patronymic, employee_profession)
SELECT 'Сменова', 'Мария', 'Ивановна',
       (SELECT profession_id FROM professions WHERE profession_name = 'Администратор')
WHERE NOT EXISTS (
    SELECT 1 FROM employees
    WHERE employee_surname = 'Сменова' AND employee_name = 'Мария'
);

INSERT INTO users (user_login, user_password_hash, user_is_active, user_employee_id, user_role_id)
VALUES
    ('admin',
     '$2a$10$bVKJ1xQs1gZ.ce1.5GeR0erqhuIaUROYWTDdxGd4wQfDIvZcOXn2a',
     TRUE,
     (SELECT employee_id FROM employees WHERE employee_surname = 'Администратов' AND employee_name = 'Александр'),
     (SELECT role_id FROM roles WHERE role_name = 'admin')),
    ('manager',
     '$2a$10$bVKJ1xQs1gZ.ce1.5GeR0erqhuIaUROYWTDdxGd4wQfDIvZcOXn2a',
     TRUE,
     (SELECT employee_id FROM employees WHERE employee_surname = 'Сменова' AND employee_name = 'Мария'),
     (SELECT role_id FROM roles WHERE role_name = 'manager'))
ON CONFLICT (user_login) DO NOTHING;

-- Скидка (в модели 00002 висит на карте).
INSERT INTO discounts (discount_name, discount_value_percent)
VALUES ('Постоянный гость', 10)
ON CONFLICT (discount_name) DO NOTHING;

-- Карты: card_number — text из 10 цифр, ведущие нули сохраняются.
INSERT INTO cards (card_number, card_name, card_discount)
SELECT '0000000001', 'K-001', (SELECT discount_id FROM discounts WHERE discount_name = 'Постоянный гость')
WHERE NOT EXISTS (SELECT 1 FROM cards WHERE card_number = '0000000001');

INSERT INTO cards (card_number, card_name, card_discount)
SELECT '0000000002', 'K-002', NULL
WHERE NOT EXISTS (SELECT 1 FROM cards WHERE card_number = '0000000002');

-- Комнаты: цена в копейках.
INSERT INTO rooms (room_name, room_persons, room_price)
VALUES
    ('Зал',          20, 30000),
    ('Переговорная',  6, 60000),
    ('Игровая',       4, 45000)
ON CONFLICT (room_name) DO NOTHING;

-- Услуги: цена в копейках.
INSERT INTO extraservices (extraservice_name, extraservice_price)
VALUES
    ('Кофе американо',  15000),
    ('Капучино',        18000),
    ('Чай',             12000),
    ('Пицца Маргарита', 45000),
    ('Сэндвич',         30000),
    ('Настольная игра', 20000),
    ('PlayStation',     30000),
    ('Принтер',         1000)
ON CONFLICT (extraservice_name) DO NOTHING;

-- Смена: демо-смена уже закрыта (shift_end заполнен).
INSERT INTO shifts (shift_start, shift_end, shift_start_employee, shift_end_employee)
SELECT now() - INTERVAL '5 hours', now() - INTERVAL '1 hour',
       (SELECT employee_id FROM employees WHERE employee_surname = 'Сменова'),
       (SELECT employee_id FROM employees WHERE employee_surname = 'Сменова')
WHERE NOT EXISTS (SELECT 1 FROM shifts);

-- Закрытый визит для демонстрации отчётов.
INSERT INTO visits (visit_status, visit_card, visit_start, visit_end, visit_final_cost, visit_shift)
SELECT (SELECT status_id FROM statuses WHERE status_name = 'closed'),
       (SELECT card_id FROM cards WHERE card_number = '0000000001'),
       now() - INTERVAL '3 hours', now() - INTERVAL '2 hours', 45000,
       (SELECT shift_id FROM shifts ORDER BY shift_id LIMIT 1)
WHERE NOT EXISTS (
    SELECT 1 FROM visits WHERE visit_card = (SELECT card_id FROM cards WHERE card_number = '0000000001')
);

INSERT INTO visits_extraservices
    (visit_extraservice_visit, visit_extraservice_extraservice,
     visit_extraservice_quantity, visit_extraservice_price_at_adding_moment)
SELECT v.visit_id, e.extraservice_id, 1, e.extraservice_price
FROM visits v
JOIN extraservices e ON e.extraservice_name = 'Капучино'
WHERE v.visit_card = (SELECT card_id FROM cards WHERE card_number = '0000000001')
  AND NOT EXISTS (
      SELECT 1 FROM visits_extraservices x
      WHERE x.visit_extraservice_visit = v.visit_id
  );

COMMIT;
