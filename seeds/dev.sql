-- Демонстрационные данные для разработки. Не является миграцией.
-- Запуск: make seed (требуется psql в PATH).
--
-- Пароль всех пользователей: admin123 (bcrypt, cost 10).
-- Хеш перегенерируется командой: go run ./cmd/hashpw -password admin123

BEGIN;

INSERT INTO professions (name)
VALUES ('Управляющий'), ('Администратор')
ON CONFLICT (name) DO NOTHING;

-- Кадры заводятся до учётных записей: users.employee_id обязателен.
INSERT INTO employees (surname, name, patronymic, profession_id)
SELECT 'Администратов', 'Александр', 'Сергеевич',
       (SELECT id FROM professions WHERE name = 'Управляющий')
WHERE NOT EXISTS (
    SELECT 1 FROM employees WHERE surname = 'Администратов' AND name = 'Александр'
);

INSERT INTO employees (surname, name, patronymic, profession_id)
SELECT 'Сменова', 'Мария', 'Ивановна',
       (SELECT id FROM professions WHERE name = 'Администратор')
WHERE NOT EXISTS (
    SELECT 1 FROM employees WHERE surname = 'Сменова' AND name = 'Мария'
);

INSERT INTO users (login, password_hash, employee_id, role_id)
VALUES
    ('admin',
     '$2a$10$bVKJ1xQs1gZ.ce1.5GeR0erqhuIaUROYWTDdxGd4wQfDIvZcOXn2a',
     (SELECT id FROM employees WHERE surname = 'Администратов' AND name = 'Александр'),
     (SELECT id FROM roles WHERE name = 'admin')),
    ('manager',
     '$2a$10$bVKJ1xQs1gZ.ce1.5GeR0erqhuIaUROYWTDdxGd4wQfDIvZcOXn2a',
     (SELECT id FROM employees WHERE surname = 'Сменова' AND name = 'Мария'),
     (SELECT id FROM roles WHERE name = 'manager'))
ON CONFLICT (login) DO NOTHING;

INSERT INTO tariffs (name, billing_type, price, min_minutes, rounding_minutes)
SELECT v.name, v.billing_type, v.price, v.min_minutes, v.rounding_minutes
FROM (VALUES
    ('Стандарт', 'per_minute', 300,   30,  1),
    ('Час',      'per_hour',   15000, 60,  60),
    ('Дневной',  'per_hour',   12000, 240, 60)
) AS v(name, billing_type, price, min_minutes, rounding_minutes)
WHERE NOT EXISTS (SELECT 1 FROM tariffs t WHERE t.name = v.name);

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

INSERT INTO guests (full_name, phone)
SELECT v.full_name, v.phone
FROM (VALUES
    ('Иван Петров',    '+7 900 000-00-01'),
    ('Мария Сидорова', '+7 900 000-00-02')
) AS v(full_name, phone)
WHERE NOT EXISTS (SELECT 1 FROM guests g WHERE g.full_name = v.full_name);

INSERT INTO cards (uid, guest_id)
SELECT '0000000001', id FROM guests WHERE full_name = 'Иван Петров'
ON CONFLICT (uid) DO NOTHING;
INSERT INTO cards (uid, guest_id)
SELECT '0000000002', id FROM guests WHERE full_name = 'Мария Сидорова'
ON CONFLICT (uid) DO NOTHING;

INSERT INTO transactions (card_id, type, amount, method, comment)
SELECT c.id, 'deposit', 100000, 'cash', 'Стартовый депозит'
FROM cards c
WHERE c.uid IN ('0000000001', '0000000002')
  AND NOT EXISTS (
      SELECT 1 FROM transactions t
      WHERE t.card_id = c.id AND t.type = 'deposit' AND t.comment = 'Стартовый депозит'
  );

COMMIT;
