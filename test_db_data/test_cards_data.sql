BEGIN;

INSERT INTO timecafeschema.cards (card_number, card_name, card_discount)
SELECT v.card_number, v.card_name, d.discount_id
FROM (VALUES
    -- постоянные гости (10%)
    ('1000000001', 'А10', 'Постоянный гость'),
    ('1000000002', 'А11', 'Постоянный гость'),
    ('1000000003', 'А12', 'Постоянный гость'),
    -- друзья заведения (20%)
    ('2000000001', 'А20',   'Друг заведения'),
    ('2000000002', 'А21',   'Друг заведения'),
    -- сотрудники (50%)
    ('5000000001', 'А50',        'Сотрудник'),
    ('5000000002', 'А51',        'Сотрудник')
) AS v(card_number, card_name, discount_name)
JOIN timecafeschema.discounts d
    ON d.discount_name = v.discount_name
ON CONFLICT (card_number) DO NOTHING;

INSERT INTO timecafeschema.cards (card_number, card_name, card_discount)
VALUES ('9000000001', 'А90', NULL)
ON CONFLICT (card_number) DO NOTHING;

COMMIT;