-- 000001_init: схема БД как в 00002_init_sql_test.sql (pgAdmin ERD).
--
-- 00002 считается актуальной моделью. Здесь она воспроизводится 1:1 по составу
-- таблиц, колонок и типов, с минимальными правками, без которых раннер её не
-- применит:
--   * добавлено CREATE SCHEMA timecafeschema (в ERD-скрипте его нет);
--   * убраны BEGIN/COMMIT: транзакцией управляет раннер;
--   * FK создаются идемпотентно (DROP CONSTRAINT IF EXISTS + ADD), чтобы
--     миграция применялась и к базе, где 00002 уже выполнен вручную;
--   * убран NOT VALID: новые таблицы, проверять FK нечего;
--   * добавлены значения справочников statuses/roles/professions, без которых
--     FK NOT NULL не дают вставить ни визит, ни учётную запись.
--
-- В рамках задачи #13 (индексы, CHECK, деньги и время):
--   * cards.card_number — text (сохраняет ведущие нули) + UNIQUE;
--   * rooms.room_persons — NOT NULL;
--   * shifts.shift_end — nullable (открытая смена);
--   * все FK-колонки получили индексы (PostgreSQL не создаёт их сам);
--   * денежные колонки — BIGINT в копейках, с комментариями;
--   * временные колонки — TIMESTAMPTZ (UTC).
--
-- CHECK-ограничения — отдельным идемпотентным файлом migrations/checks.sql.
-- Что ещё стоит поправить в самой модели — docs/knowledge/erd-remarks.md.

CREATE SCHEMA IF NOT EXISTS timecafeschema;

-- Справочники и карты ----------------------------------------------------------

CREATE TABLE IF NOT EXISTS timecafeschema.discounts
(
    discount_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    discount_name text NOT NULL,
    discount_value_percent integer NOT NULL,
    PRIMARY KEY (discount_id),
    CONSTRAINT discount_name_uq UNIQUE (discount_name)
);

COMMENT ON TABLE timecafeschema.discounts
    IS 'table for discounts';

CREATE TABLE IF NOT EXISTS timecafeschema.cards
(
    card_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    card_number text NOT NULL,
    card_name text NOT NULL,
    card_discount integer,
    PRIMARY KEY (card_id)
);

COMMENT ON TABLE timecafeschema.cards
    IS 'table for cards';

CREATE TABLE IF NOT EXISTS timecafeschema.statuses
(
    status_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    status_name text NOT NULL,
    PRIMARY KEY (status_id),
    CONSTRAINT status_name_uq UNIQUE (status_name)
);

CREATE TABLE IF NOT EXISTS timecafeschema.extraservices
(
    extraservice_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    extraservice_name text NOT NULL,
    extraservice_price bigint NOT NULL,
    extraservice_description text,
    PRIMARY KEY (extraservice_id),
    CONSTRAINT extraservice_name_uq UNIQUE (extraservice_name)
);

CREATE TABLE IF NOT EXISTS timecafeschema.rooms
(
    room_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    room_name text NOT NULL,
    room_persons integer NOT NULL,
    room_price bigint NOT NULL,
    PRIMARY KEY (room_id),
    CONSTRAINT room_name_uq UNIQUE (room_name)
);

CREATE TABLE IF NOT EXISTS timecafeschema.professions
(
    profession_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    profession_name text NOT NULL,
    PRIMARY KEY (profession_id),
    CONSTRAINT profession_name_uq UNIQUE (profession_name)
);

COMMENT ON TABLE timecafeschema.professions
    IS 'table for timecafe workers professions';

-- Персонал и учётные записи ----------------------------------------------------

CREATE TABLE IF NOT EXISTS timecafeschema.employees
(
    employee_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    employee_surname text NOT NULL,
    employee_name text NOT NULL,
    employee_patronymic text,
    employee_profession integer,
    CONSTRAINT employee_id PRIMARY KEY (employee_id)
);

COMMENT ON TABLE timecafeschema.employees
    IS 'table for timecafe workers data';

CREATE TABLE IF NOT EXISTS timecafeschema.roles
(
    role_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    role_name text NOT NULL,
    PRIMARY KEY (role_id),
    CONSTRAINT role_name_uq UNIQUE (role_name)
);

CREATE TABLE IF NOT EXISTS timecafeschema.users
(
    user_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    user_login text NOT NULL,
    user_password_hash text NOT NULL,
    user_is_active boolean NOT NULL,
    user_employee_id integer NOT NULL,
    user_role_id integer NOT NULL,
    PRIMARY KEY (user_id),
    CONSTRAINT user_login_uq UNIQUE (user_login)
);

-- Смены, брони и визиты --------------------------------------------------------

CREATE TABLE IF NOT EXISTS timecafeschema.shifts
(
    shift_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    shift_start timestamp with time zone NOT NULL,
    shift_end timestamp with time zone,
    shift_start_employee integer,
    shift_end_employee integer,
    PRIMARY KEY (shift_id)
);

CREATE TABLE IF NOT EXISTS timecafeschema.visits
(
    visit_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    visit_status integer NOT NULL,
    visit_card integer,
    visit_start timestamp with time zone NOT NULL,
    visit_end timestamp with time zone,
    visit_final_cost bigint,
    visit_shift integer,
    visit_reservation integer,
    PRIMARY KEY (visit_id)
);

CREATE TABLE IF NOT EXISTS timecafeschema.reservations
(
    reservation_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    reservation_client_name text NOT NULL,
    reservation_client_phone text NOT NULL,
    reservation_room integer,
    reservation_start timestamp with time zone NOT NULL,
    reservation_end timestamp with time zone,
    reservation_employee_accept integer,
    PRIMARY KEY (reservation_id)
);

CREATE TABLE IF NOT EXISTS timecafeschema.visits_extraservices
(
    visit_extraservice_id integer NOT NULL GENERATED ALWAYS AS IDENTITY,
    visit_extraservice_visit integer NOT NULL,
    visit_extraservice_extraservice integer,
    visit_extraservice_quantity integer NOT NULL DEFAULT 1,
    visit_extraservice_price_at_adding_moment bigint NOT NULL,
    visit_extraservice_employee integer,
    PRIMARY KEY (visit_extraservice_id)
);

-- Уникальность и NOT NULL для уже существующей базы ---------------------------

ALTER TABLE IF EXISTS timecafeschema.cards
    ALTER COLUMN card_number TYPE text USING card_number::text;
ALTER TABLE IF EXISTS timecafeschema.cards
    DROP CONSTRAINT IF EXISTS card_number_uq;
ALTER TABLE IF EXISTS timecafeschema.cards
    ADD CONSTRAINT card_number_uq UNIQUE (card_number);

ALTER TABLE IF EXISTS timecafeschema.rooms
    ALTER COLUMN room_persons SET NOT NULL;

ALTER TABLE IF EXISTS timecafeschema.shifts
    ALTER COLUMN shift_end DROP NOT NULL;

-- Внешние ключи ----------------------------------------------------------------

ALTER TABLE IF EXISTS timecafeschema.cards
    DROP CONSTRAINT IF EXISTS card_discount;
ALTER TABLE IF EXISTS timecafeschema.cards
    ADD CONSTRAINT card_discount FOREIGN KEY (card_discount)
    REFERENCES timecafeschema.discounts (discount_id) MATCH SIMPLE
    ON UPDATE CASCADE
    ON DELETE SET NULL;

ALTER TABLE IF EXISTS timecafeschema.employees
    DROP CONSTRAINT IF EXISTS employer_profession_fk;
ALTER TABLE IF EXISTS timecafeschema.employees
    ADD CONSTRAINT employer_profession_fk FOREIGN KEY (employee_profession)
    REFERENCES timecafeschema.professions (profession_id) MATCH SIMPLE
    ON UPDATE CASCADE
    ON DELETE SET NULL;

COMMENT ON CONSTRAINT employer_profession_fk ON timecafeschema.employees
    IS 'FK to show what`s employer profession';

ALTER TABLE IF EXISTS timecafeschema.shifts
    DROP CONSTRAINT IF EXISTS shift_start_employee_fk;
ALTER TABLE IF EXISTS timecafeschema.shifts
    ADD CONSTRAINT shift_start_employee_fk FOREIGN KEY (shift_start_employee)
    REFERENCES timecafeschema.employees (employee_id) MATCH SIMPLE
    ON UPDATE CASCADE
    ON DELETE SET NULL;

ALTER TABLE IF EXISTS timecafeschema.shifts
    DROP CONSTRAINT IF EXISTS shift_end_employee_fk;
ALTER TABLE IF EXISTS timecafeschema.shifts
    ADD CONSTRAINT shift_end_employee_fk FOREIGN KEY (shift_end_employee)
    REFERENCES timecafeschema.employees (employee_id) MATCH SIMPLE
    ON UPDATE CASCADE
    ON DELETE SET NULL;

ALTER TABLE IF EXISTS timecafeschema.visits
    DROP CONSTRAINT IF EXISTS visit_status_fk;
ALTER TABLE IF EXISTS timecafeschema.visits
    ADD CONSTRAINT visit_status_fk FOREIGN KEY (visit_status)
    REFERENCES timecafeschema.statuses (status_id) MATCH SIMPLE
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE IF EXISTS timecafeschema.visits
    DROP CONSTRAINT IF EXISTS visit_card_fk;
ALTER TABLE IF EXISTS timecafeschema.visits
    ADD CONSTRAINT visit_card_fk FOREIGN KEY (visit_card)
    REFERENCES timecafeschema.cards (card_id) MATCH SIMPLE
    ON UPDATE CASCADE
    ON DELETE SET NULL;

ALTER TABLE IF EXISTS timecafeschema.visits
    DROP CONSTRAINT IF EXISTS visit_shift_fk;
ALTER TABLE IF EXISTS timecafeschema.visits
    ADD CONSTRAINT visit_shift_fk FOREIGN KEY (visit_shift)
    REFERENCES timecafeschema.shifts (shift_id) MATCH SIMPLE
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE IF EXISTS timecafeschema.visits
    DROP CONSTRAINT IF EXISTS visit_reservation_fk;
ALTER TABLE IF EXISTS timecafeschema.visits
    ADD CONSTRAINT visit_reservation_fk FOREIGN KEY (visit_reservation)
    REFERENCES timecafeschema.reservations (reservation_id) MATCH SIMPLE
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE IF EXISTS timecafeschema.reservations
    DROP CONSTRAINT IF EXISTS reservation_room_fk;
ALTER TABLE IF EXISTS timecafeschema.reservations
    ADD CONSTRAINT reservation_room_fk FOREIGN KEY (reservation_room)
    REFERENCES timecafeschema.rooms (room_id) MATCH SIMPLE
    ON UPDATE CASCADE
    ON DELETE SET NULL;

ALTER TABLE IF EXISTS timecafeschema.reservations
    DROP CONSTRAINT IF EXISTS reservation_employee_fk;
ALTER TABLE IF EXISTS timecafeschema.reservations
    ADD CONSTRAINT reservation_employee_fk FOREIGN KEY (reservation_employee_accept)
    REFERENCES timecafeschema.employees (employee_id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;

ALTER TABLE IF EXISTS timecafeschema.users
    DROP CONSTRAINT IF EXISTS user_employee_fk;
ALTER TABLE IF EXISTS timecafeschema.users
    ADD CONSTRAINT user_employee_fk FOREIGN KEY (user_employee_id)
    REFERENCES timecafeschema.employees (employee_id) MATCH SIMPLE
    ON UPDATE CASCADE
    ON DELETE CASCADE;

ALTER TABLE IF EXISTS timecafeschema.users
    DROP CONSTRAINT IF EXISTS user_role_fk;
ALTER TABLE IF EXISTS timecafeschema.users
    ADD CONSTRAINT user_role_fk FOREIGN KEY (user_role_id)
    REFERENCES timecafeschema.roles (role_id) MATCH SIMPLE
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE IF EXISTS timecafeschema.visits_extraservices
    DROP CONSTRAINT IF EXISTS ve_visit_fk;
ALTER TABLE IF EXISTS timecafeschema.visits_extraservices
    ADD CONSTRAINT ve_visit_fk FOREIGN KEY (visit_extraservice_visit)
    REFERENCES timecafeschema.visits (visit_id) MATCH SIMPLE
    ON UPDATE CASCADE
    ON DELETE CASCADE;

ALTER TABLE IF EXISTS timecafeschema.visits_extraservices
    DROP CONSTRAINT IF EXISTS ve_extraservice_fk;
ALTER TABLE IF EXISTS timecafeschema.visits_extraservices
    ADD CONSTRAINT ve_extraservice_fk FOREIGN KEY (visit_extraservice_extraservice)
    REFERENCES timecafeschema.extraservices (extraservice_id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;

ALTER TABLE IF EXISTS timecafeschema.visits_extraservices
    DROP CONSTRAINT IF EXISTS ve_employee_fk;
ALTER TABLE IF EXISTS timecafeschema.visits_extraservices
    ADD CONSTRAINT ve_employee_fk FOREIGN KEY (visit_extraservice_employee)
    REFERENCES timecafeschema.employees (employee_id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;

-- Индексы по FK-колонкам --------------------------------------------------------
-- PostgreSQL не создаёт индексы на дочерние колонки FK автоматически.

CREATE INDEX IF NOT EXISTS idx_cards_card_discount
    ON timecafeschema.cards (card_discount);

CREATE INDEX IF NOT EXISTS idx_employees_employee_profession
    ON timecafeschema.employees (employee_profession);

CREATE INDEX IF NOT EXISTS idx_shifts_shift_start_employee
    ON timecafeschema.shifts (shift_start_employee);

CREATE INDEX IF NOT EXISTS idx_shifts_shift_end_employee
    ON timecafeschema.shifts (shift_end_employee);

CREATE INDEX IF NOT EXISTS idx_users_user_employee_id
    ON timecafeschema.users (user_employee_id);

CREATE INDEX IF NOT EXISTS idx_users_user_role_id
    ON timecafeschema.users (user_role_id);

CREATE INDEX IF NOT EXISTS idx_visits_visit_status
    ON timecafeschema.visits (visit_status);

CREATE INDEX IF NOT EXISTS idx_visits_visit_card
    ON timecafeschema.visits (visit_card);

CREATE INDEX IF NOT EXISTS idx_visits_visit_shift
    ON timecafeschema.visits (visit_shift);

CREATE INDEX IF NOT EXISTS idx_visits_visit_reservation
    ON timecafeschema.visits (visit_reservation);

CREATE INDEX IF NOT EXISTS idx_reservations_reservation_room
    ON timecafeschema.reservations (reservation_room);

CREATE INDEX IF NOT EXISTS idx_reservations_reservation_employee_accept
    ON timecafeschema.reservations (reservation_employee_accept);

CREATE INDEX IF NOT EXISTS idx_visits_extraservices_visit
    ON timecafeschema.visits_extraservices (visit_extraservice_visit);

CREATE INDEX IF NOT EXISTS idx_visits_extraservices_service
    ON timecafeschema.visits_extraservices (visit_extraservice_extraservice);

CREATE INDEX IF NOT EXISTS idx_visits_extraservices_employee
    ON timecafeschema.visits_extraservices (visit_extraservice_employee);

-- Денежные колонки: единица измерения — копейки (BIGINT) ------------------------

COMMENT ON COLUMN timecafeschema.extraservices.extraservice_price
    IS 'Цена услуги в копейках (BIGINT)';

COMMENT ON COLUMN timecafeschema.rooms.room_price
    IS 'Цена комнаты в копейках (BIGINT)';

COMMENT ON COLUMN timecafeschema.visits.visit_final_cost
    IS 'Итоговая стоимость визита в копейках (BIGINT)';

COMMENT ON COLUMN timecafeschema.visits_extraservices.visit_extraservice_price_at_adding_moment
    IS 'Цена услуги на момент добавления в копейках (BIGINT)';

-- Значения справочников --------------------------------------------------------
-- Без них FK NOT NULL не дают создать ни визит, ни учётную запись.
-- В 00002 этих данных нет; добавлены здесь, чтобы схема была рабочей.

INSERT INTO timecafeschema.statuses (status_name) VALUES
    ('active'), ('closed'), ('canceled')
ON CONFLICT (status_name) DO NOTHING;

INSERT INTO timecafeschema.roles (role_name) VALUES
    ('admin'), ('manager')
ON CONFLICT (role_name) DO NOTHING;

INSERT INTO timecafeschema.professions (profession_name) VALUES
    ('Управляющий'), ('Администратор')
ON CONFLICT (profession_name) DO NOTHING;
