BEGIN;

INSERT INTO timecafeschema.visits
    (visit_status, visit_card, visit_start, visit_end,
     visit_final_cost, visit_shift, visit_reservation)
VALUES
    -- 1. Закрытое посещение по брони №1 (Иванов Иван, Стандарт 18:00–20:00),
    --    со скидочной картой «Постоянный гость» 10%, в смене №1 (Иванова/Петров)
    ((SELECT status_id FROM timecafeschema.statuses WHERE status_name = 'закрыт'),
     (SELECT card_id  FROM timecafeschema.cards    WHERE card_number = '1000000001'),
     '2026-12-16 18:05+03', '2026-12-16 19:55+03',
     550, 1, 1),

    -- 2. Закрытое посещение без брони и без карты, днём в смене №1
    ((SELECT status_id FROM timecafeschema.statuses WHERE status_name = 'закрыт'),
     NULL,
     '2026-12-16 13:00+03', '2026-12-16 17:00+03',
     900, 1, NULL),

    -- 3. Закрытое ночное посещение в смене №2 (Петров/Сидорова),
    --    карта «Друг заведения» 20%
    ((SELECT status_id FROM timecafeschema.statuses WHERE status_name = 'закрыт'),
     (SELECT card_id  FROM timecafeschema.cards    WHERE card_number = '2000000001'),
     '2026-12-16 20:15+03', '2026-12-16 22:30+03',
     1300, 2, NULL),

    -- 4. Закрытое ночное посещение в смене №2,
    --    карта «Сотрудник» 50%
    ((SELECT status_id FROM timecafeschema.statuses WHERE status_name = 'закрыт'),
     (SELECT card_id  FROM timecafeschema.cards    WHERE card_number = '5000000001'),
     '2026-12-17 02:00+03', '2026-12-17 06:30+03',
     350, 2, NULL),

    -- 5. ОТКРЫТОЕ посещение на открытой смене №3 (Сидорова, 17.12 08:00 → NULL),
    --    по брони №3 (Сидоров Пётр, VIP 12:00–18:00),
    --    карта «Постоянный гость»
    ((SELECT status_id FROM timecafeschema.statuses WHERE status_name = 'открыт'),
     (SELECT card_id  FROM timecafeschema.cards    WHERE card_number = '1000000002'),
     '2026-12-17 12:10+03', NULL,
     NULL, 3, 3);

COMMIT;