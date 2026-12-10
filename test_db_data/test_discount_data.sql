BEGIN;
INSERT INTO timecafeschema.discounts (discount_name, discount_value_percent)
VALUES
    ('Постоянный гость', 10),
    ('Друг заведения',   20),
    ('Сотрудник',        50)
ON CONFLICT (discount_name) DO NOTHING;
COMMIT;