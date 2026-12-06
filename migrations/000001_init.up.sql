-- 000001_init: базовая схема тайм-кафе (целевая модель ТЗ v2.0).
--
-- Соглашения:
--   * схема public, без префиксов в именах таблиц (О-6);
--   * деньги — BIGINT в копейках, никогда не float/numeric/money (И-1);
--   * время — TIMESTAMPTZ, хранение в UTC (О-9);
--   * статусы — TEXT + CHECK, без enum-типов;
--   * CHECK пишем прямо в CREATE TABLE: down-миграция убирает их вместе с таблицей.
--
-- Инварианты, которые держит схема: И-2…И-6, И-10, И-13…И-15.
-- И-7…И-9, И-11, И-12 проверяются приложением и QA-тестами.

-- Нужен для EXCLUDE-ограничения по брони (room_id WITH =).
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- Справочники и персонал -------------------------------------------------------

CREATE TABLE roles (
    id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name TEXT NOT NULL UNIQUE CHECK (btrim(name) <> '')
);

-- Роли системы. «Сотрудник» и «гость» пользователями не являются (ТЗ 3.3).
INSERT INTO roles (name) VALUES ('admin'), ('manager');

CREATE TABLE professions (
    id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name TEXT NOT NULL UNIQUE CHECK (btrim(name) <> '')
);

-- Справочник профессий создаётся при первом запуске (ТЗ 4.3.5).
INSERT INTO professions (name) VALUES ('Управляющий'), ('Администратор');

-- Кадры: справочник сотрудников, в систему не входят (ТЗ 3.3).
CREATE TABLE employees (
    id            BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    last_name     TEXT        NOT NULL CHECK (btrim(last_name) <> ''),
    first_name    TEXT        NOT NULL CHECK (btrim(first_name) <> ''),
    patronymic    TEXT,
    profession_id BIGINT      REFERENCES professions (id) ON DELETE SET NULL,
    is_active     BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX employees_profession_id_idx ON employees (profession_id);

-- Учётная запись ссылается на сотрудника (Ф-07) и на роль (Ф-03).
CREATE TABLE users (
    id            BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    login         TEXT        NOT NULL UNIQUE
                              CHECK (login ~ '^[A-Za-z0-9_.-]{3,32}$'),
    password_hash TEXT        NOT NULL,
    employee_id   BIGINT      NOT NULL REFERENCES employees (id) ON DELETE CASCADE,
    role_id       BIGINT      NOT NULL REFERENCES roles (id) ON DELETE RESTRICT,
    is_active     BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX users_role_id_idx ON users (role_id);
CREATE INDEX users_employee_id_idx ON users (employee_id);

-- Скидки и гости ---------------------------------------------------------------

CREATE TABLE discounts (
    id         BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       TEXT        NOT NULL UNIQUE CHECK (btrim(name) <> ''),
    -- percent: value — проценты 0..100; fixed: value — копейки
    type       TEXT        NOT NULL CHECK (type IN ('percent', 'fixed')),
    value      BIGINT      NOT NULL CHECK (value >= 0),
    is_active  BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT discounts_percent_range
        CHECK (type <> 'percent' OR value <= 100)
);

-- Гость. Скидка и депозит принадлежат гостю, а не карте (Ф-39, Ф-60).
CREATE TABLE clients (
    id             BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name      TEXT        NOT NULL CHECK (btrim(full_name) <> ''),
    phone          TEXT,
    notes          TEXT        NOT NULL DEFAULT '',
    discount_id    BIGINT      REFERENCES discounts (id) ON DELETE SET NULL,
    deposit_amount BIGINT      NOT NULL DEFAULT 0 CHECK (deposit_amount >= 0),
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX clients_discount_id_idx ON clients (discount_id);
CREATE INDEX clients_phone_idx ON clients (phone) WHERE phone IS NOT NULL;

-- Оборотные карты --------------------------------------------------------------

-- Карта — только физический ключ: ни денег, ни скидки, ни истории (Ф-30…Ф-39).
CREATE TABLE cards (
    id             BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uid            TEXT        NOT NULL UNIQUE CHECK (uid ~ '^[0-9A-F]{10}$'),
    printed_number TEXT        NOT NULL UNIQUE CHECK (btrim(printed_number) <> ''),
    status         TEXT        NOT NULL DEFAULT 'free'
                               CHECK (status IN ('free', 'in_use', 'blocked', 'lost')),
    comment        TEXT        NOT NULL DEFAULT '',
    blocked_at     TIMESTAMPTZ,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT cards_blocked_has_date
        CHECK (status NOT IN ('blocked', 'lost') OR blocked_at IS NOT NULL)
);

CREATE INDEX cards_status_idx ON cards (status);

-- Комнаты и услуги -------------------------------------------------------------

CREATE TABLE rooms (
    id               BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name             TEXT        NOT NULL UNIQUE CHECK (btrim(name) <> ''),
    capacity         INTEGER     CHECK (capacity IS NULL OR capacity > 0),
    price_per_hour   BIGINT      NOT NULL CHECK (price_per_hour >= 0),
    min_minutes      INTEGER     NOT NULL DEFAULT 0 CHECK (min_minutes >= 0),
    rounding_minutes INTEGER     NOT NULL DEFAULT 1 CHECK (rounding_minutes > 0),
    is_active        BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX rooms_active_idx ON rooms (is_active);

CREATE TABLE services (
    id         BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       TEXT        NOT NULL UNIQUE CHECK (btrim(name) <> ''),
    category   TEXT        NOT NULL DEFAULT 'other'
                           CHECK (category IN ('drinks', 'food', 'games', 'other')),
    price      BIGINT      NOT NULL CHECK (price >= 0),
    unit       TEXT        NOT NULL DEFAULT 'шт' CHECK (btrim(unit) <> ''),
    is_active  BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX services_category_idx ON services (category) WHERE is_active;

-- Смены ------------------------------------------------------------------------

CREATE TABLE shifts (
    id         BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    opened_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    closed_at  TIMESTAMPTZ,
    opened_by  BIGINT      NOT NULL REFERENCES users (id) ON DELETE RESTRICT,
    closed_by  BIGINT      REFERENCES users (id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT shifts_period_ck
        CHECK (closed_at IS NULL OR closed_at >= opened_at),
    CONSTRAINT shifts_closed_by_ck
        CHECK (closed_at IS NULL OR closed_by IS NOT NULL),
    CONSTRAINT shifts_max_duration_ck
        CHECK (closed_at IS NULL OR closed_at <= opened_at + INTERVAL '12 hours')
);

-- У сотрудника не больше одной открытой смены (Ф-75).
CREATE UNIQUE INDEX shifts_one_open_per_user ON shifts (opened_by) WHERE closed_at IS NULL;
CREATE INDEX shifts_opened_at_idx ON shifts (opened_at DESC);

-- Брони ------------------------------------------------------------------------

CREATE TABLE reservations (
    id            BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    client_id     BIGINT      NOT NULL REFERENCES clients (id) ON DELETE RESTRICT,
    room_id       BIGINT      NOT NULL REFERENCES rooms (id) ON DELETE RESTRICT,
    started_at    TIMESTAMPTZ NOT NULL,
    finished_at   TIMESTAMPTZ NOT NULL,
    status        TEXT        NOT NULL DEFAULT 'active'
                              CHECK (status IN ('active', 'completed', 'canceled', 'no_show')),
    cancel_reason TEXT        NOT NULL DEFAULT '',
    created_by    BIGINT      NOT NULL REFERENCES users (id) ON DELETE RESTRICT,
    canceled_by   BIGINT      REFERENCES users (id) ON DELETE SET NULL,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT reservations_period_ck CHECK (finished_at > started_at),
    -- Активные брони одной комнаты не пересекаются по времени (И-13).
    CONSTRAINT reservations_no_overlap EXCLUDE USING gist (
        room_id WITH =,
        tstzrange(started_at, finished_at) WITH &&
    ) WHERE (status = 'active')
);

CREATE INDEX reservations_room_started_idx ON reservations (room_id, started_at);
CREATE INDEX reservations_client_id_idx ON reservations (client_id);

-- Визиты -----------------------------------------------------------------------

CREATE TABLE visits (
    id              BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    client_id       BIGINT      NOT NULL REFERENCES clients (id) ON DELETE RESTRICT,
    card_id         BIGINT      NOT NULL REFERENCES cards (id) ON DELETE RESTRICT,
    room_id         BIGINT      NOT NULL REFERENCES rooms (id) ON DELETE RESTRICT,
    shift_id        BIGINT      NOT NULL REFERENCES shifts (id) ON DELETE RESTRICT,
    reservation_id  BIGINT      REFERENCES reservations (id) ON DELETE SET NULL,
    discount_id     BIGINT      REFERENCES discounts (id) ON DELETE SET NULL,
    status          TEXT        NOT NULL DEFAULT 'active'
                                CHECK (status IN ('active', 'closed', 'canceled')),
    started_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    finished_at     TIMESTAMPTZ,
    billed_minutes  INTEGER     NOT NULL DEFAULT 0 CHECK (billed_minutes >= 0),
    time_amount     BIGINT      NOT NULL DEFAULT 0 CHECK (time_amount >= 0),
    services_amount BIGINT      NOT NULL DEFAULT 0 CHECK (services_amount >= 0),
    discount_amount BIGINT      NOT NULL DEFAULT 0 CHECK (discount_amount >= 0),
    total_amount    BIGINT      NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
    opened_by       BIGINT      REFERENCES users (id) ON DELETE SET NULL,
    closed_by       BIGINT      REFERENCES users (id) ON DELETE SET NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT visits_period_ck
        CHECK (finished_at IS NULL OR finished_at >= started_at),
    CONSTRAINT visits_active_has_no_end
        CHECK (status <> 'active' OR finished_at IS NULL),
    CONSTRAINT visits_closed_has_end
        CHECK (status <> 'closed' OR finished_at IS NOT NULL),
    -- Скидка не превышает стоимость времени (И-15).
    CONSTRAINT visits_discount_within_time
        CHECK (discount_amount <= time_amount),
    -- Итог = время + услуги − скидка (И-2).
    CONSTRAINT visits_total_matches
        CHECK (total_amount = time_amount + services_amount - discount_amount)
);

-- У гостя и у карты — не больше одного активного визита (И-5, И-6).
CREATE UNIQUE INDEX visits_one_active_per_client ON visits (client_id) WHERE status = 'active';
CREATE UNIQUE INDEX visits_one_active_per_card ON visits (card_id) WHERE status = 'active';
CREATE INDEX visits_status_started_idx ON visits (status, started_at DESC);
CREATE INDEX visits_room_id_idx ON visits (room_id);
CREATE INDEX visits_shift_id_idx ON visits (shift_id);
CREATE INDEX visits_started_at_idx ON visits (started_at DESC);

-- Услуги в визите --------------------------------------------------------------

CREATE TABLE visit_services (
    id              BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    visit_id        BIGINT      NOT NULL REFERENCES visits (id) ON DELETE CASCADE,
    service_id      BIGINT      NOT NULL REFERENCES services (id) ON DELETE RESTRICT,
    -- снимок названия: правка прайса не меняет старые чеки (И-9)
    service_name    TEXT        NOT NULL CHECK (btrim(service_name) <> ''),
    qty             INTEGER     NOT NULL DEFAULT 1 CHECK (qty > 0),
    price_at_moment BIGINT      NOT NULL CHECK (price_at_moment >= 0),
    amount          BIGINT      GENERATED ALWAYS AS (qty * price_at_moment) STORED,
    added_by        BIGINT      REFERENCES users (id) ON DELETE SET NULL,
    added_at        TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX visit_services_visit_id_idx ON visit_services (visit_id);
CREATE INDEX visit_services_service_id_idx ON visit_services (service_id);

-- Оплаты -----------------------------------------------------------------------

-- Постоплата при закрытии: одна или несколько оплат на визит (Ф-56…Ф-58).
CREATE TABLE payments (
    id             BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    visit_id       BIGINT      NOT NULL REFERENCES visits (id) ON DELETE RESTRICT,
    method         TEXT        NOT NULL CHECK (method IN ('cash', 'card', 'transfer')),
    amount         BIGINT      NOT NULL CHECK (amount > 0),
    receipt_number TEXT        NOT NULL UNIQUE CHECK (btrim(receipt_number) <> ''),
    paid_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
    employee_id    BIGINT      REFERENCES employees (id) ON DELETE SET NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX payments_visit_id_idx ON payments (visit_id);
CREATE INDEX payments_paid_at_idx ON payments (paid_at DESC);

-- Аудит и настройки ------------------------------------------------------------

CREATE TABLE audit_log (
    id         BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id    BIGINT      REFERENCES users (id) ON DELETE SET NULL,
    action     TEXT        NOT NULL,
    entity     TEXT        NOT NULL,
    entity_id  BIGINT,
    payload    JSONB       NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX audit_log_created_idx ON audit_log (created_at DESC);
CREATE INDEX audit_log_entity_idx ON audit_log (entity, entity_id);

CREATE TABLE settings (
    key        TEXT        PRIMARY KEY,
    value      TEXT        NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Настройки по умолчанию создаются при первом запуске (ТЗ 4.3.5).
INSERT INTO settings (key, value) VALUES
    ('cafe.name', 'Тайм-кафе'),
    ('card.uid_format', 'hex10'),
    ('discount.max_percent', '100'),
    ('reservation.no_show_minutes', '15');
