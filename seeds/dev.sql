-- Демонстрационные данные для разработки. Не является миграцией.
-- Запуск: make seed (требуется psql в PATH).
--
-- Пароль всех пользователей: admin123 (bcrypt, cost 10).
-- Хеш перегенерируется командой: go run ./cmd/hashpw -password admin123
--
-- Скрипт идемпотентен: повторный запуск не создаёт дублей.

BEGIN;

-- Сотрудники: учётная запись обязана ссылаться на сотрудника.
INSERT INTO employees (last_name, first_name, patronymic, profession_id)
SELECT 'Администратов', 'Александр', 'Сергеевич',
       (SELECT id FROM professions WHERE name = 'Управляющий')
WHERE NOT EXISTS (
    SELECT 1 FROM employees WHERE last_name = 'Администратов' AND first_name = 'Александр'
);

INSERT INTO employees (last_name, first_name, patronymic, profession_id)
SELECT 'Сменова', 'Мария', 'Ивановна',
       (SELECT id FROM professions WHERE name = 'Администратор')
WHERE NOT EXISTS (
    SELECT 1 FROM employees WHERE last_name = 'Сменова' AND first_name = 'Мария'
);

INSERT INTO users (login, password_hash, employee_id, role_id)
VALUES
    ('admin',
     '$2a$10$bVKJ1xQs1gZ.ce1.5GeR0erqhuIaUROYWTDdxGd4wQfDIvZcOXn2a',
     (SELECT id FROM employees WHERE last_name = 'Администратов' AND first_name = 'Александр'),
     (SELECT id FROM roles WHERE name = 'admin')),
    ('manager',
     '$2a$10$bVKJ1xQs1gZ.ce1.5GeR0erqhuIaUROYWTDdxGd4wQfDIvZcOXn2a',
     (SELECT id FROM employees WHERE last_name = 'Сменова' AND first_name = 'Мария'),
     (SELECT id FROM roles WHERE name = 'manager'))
ON CONFLICT (login) DO NOTHING;

-- Скидка и гости: скидка принадлежит гостю, а не карте.
INSERT INTO discounts (name, type, value)
VALUES ('Постоянный гость', 'percent', 10)
ON CONFLICT (name) DO NOTHING;

INSERT INTO clients (full_name, phone, discount_id)
SELECT v.full_name, v.phone,
       CASE WHEN v.full_name = 'Иван Петров'
            THEN (SELECT id FROM discounts WHERE name = 'Постоянный гость')
       END
FROM (VALUES
    ('Иван Петров',    '+7 900 000-00-01'),
    ('Мария Сидорова', '+7 900 000-00-02')
) AS v(full_name, phone)
WHERE NOT EXISTS (SELECT 1 FROM clients c WHERE c.full_name = v.full_name);

-- Карты лежат в пуле; привязка появляется только через активный визит.
INSERT INTO cards (uid, printed_number)
VALUES
    ('0000000001', 'K-001'),
    ('0000000002', 'K-002')
ON CONFLICT (uid) DO NOTHING;

-- Комнаты: цена за час в копейках, минимум и шаг округления в минутах.
INSERT INTO rooms (name, capacity, price_per_hour, min_minutes, rounding_minutes)
SELECT v.name, v.capacity, v.price, v.min_minutes, v.rounding
FROM (VALUES
    ('Зал',          20, 30000, 30, 15),
    ('Переговорная',  6, 60000, 60, 15),
    ('Игровая',       4, 45000, 30, 30)
) AS v(name, capacity, price, min_minutes, rounding)
WHERE NOT EXISTS (SELECT 1 FROM rooms r WHERE r.name = v.name);

-- Услуги: цена в копейках.
INSERT INTO services (name, category, price, unit)
SELECT v.name, v.category, v.price, v.unit
FROM (VALUES
    ('Кофе американо',   'drinks', 15000, 'шт'),
    ('Капучино',         'drinks', 18000, 'шт'),
    ('Чай',              'drinks', 12000, 'шт'),
    ('Пицца Маргарита',  'food',   45000, 'шт'),
    ('Сэндвич',          'food',   30000, 'шт'),
    ('Настольная игра',  'games',  20000, 'шт'),
    ('PlayStation',      'games',  30000, 'час'),
    ('Принтер',          'other',  1000,  'шт')
) AS v(name, category, price, unit)
WHERE NOT EXISTS (SELECT 1 FROM services s WHERE s.name = v.name);

-- Открытая смена администратора: без неё нельзя открыть визит (И-14).
INSERT INTO shifts (opened_by)
SELECT u.id FROM users u
WHERE u.login = 'admin'
  AND NOT EXISTS (SELECT 1 FROM shifts s WHERE s.closed_at IS NULL);

-- Закрытый визит для демонстрации отчётов и чека:
-- время 300 ₽ + услуги 180 ₽ − скидка 30 ₽ = 450 ₽.
INSERT INTO visits (client_id, card_id, room_id, shift_id, discount_id, status,
                    started_at, finished_at, billed_minutes,
                    time_amount, services_amount, discount_amount, total_amount,
                    opened_by, closed_by)
SELECT c.id, card.id, r.id, s.id,
       (SELECT id FROM discounts WHERE name = 'Постоянный гость'),
       'closed',
       now() - INTERVAL '3 hours', now() - INTERVAL '2 hours',
       60, 30000, 18000, 3000, 45000,
       u.id, u.id
FROM clients c
JOIN cards card ON card.uid = '0000000001'
JOIN rooms r ON r.name = 'Зал'
JOIN shifts s ON s.closed_at IS NULL
JOIN users u ON u.login = 'admin'
WHERE c.full_name = 'Иван Петров'
  AND NOT EXISTS (SELECT 1 FROM visits v WHERE v.card_id = card.id);

INSERT INTO visit_services (visit_id, service_id, service_name, qty, price_at_moment)
SELECT v.id, s.id, s.name, 1, s.price
FROM visits v
JOIN services s ON s.name = 'Капучино'
WHERE v.status = 'closed'
  AND NOT EXISTS (SELECT 1 FROM visit_services vs WHERE vs.visit_id = v.id);

INSERT INTO payments (visit_id, method, amount, receipt_number, employee_id)
SELECT v.id, 'cash', v.total_amount,
       'R-' || lpad(v.id::text, 6, '0'),
       (SELECT id FROM employees WHERE last_name = 'Сменова' AND first_name = 'Мария')
FROM visits v
WHERE v.status = 'closed'
  AND NOT EXISTS (SELECT 1 FROM payments p WHERE p.visit_id = v.id);

COMMIT;
