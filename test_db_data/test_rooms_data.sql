BEGIN;
INSERT INTO timecafeschema.rooms (room_name, room_persons, room_price)
VALUES
    ('Стандарт',  2, 300),
    ('Комфорт',   4, 500),
    ('Компания',  6, 700),
    ('VIP',       8, 1000)
ON CONFLICT (room_name) DO NOTHING;
COMMIT;