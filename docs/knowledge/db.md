# База данных TimeCafe

Владелец раздела — агент `db`. Здесь **карта** схемы и правил, а не копия
DDL: точные колонки всегда смотри в миграциях.

## 1. Источники схемы

| Файл | Роль | Применяет раннер? |
|---|---|---|
| `migrations/000001_init.up.sql` + `.down.sql` | единственная рабочая миграция, целевая модель ТЗ v2.0 | **да** |
| `migrations/00002_init_sql_test.sql` | ERD-скрипт из pgAdmin, исторический ориентир | нет |
| `migrations/checks.sql` | CHECK для старой схемы `timecafeschema`, устарел | нет |

Раннер [`internal/db/migrate.go`](../../internal/db/migrate.go) берёт только
`*.up.sql`, сортирует по имени и оборачивает каждый файл в транзакцию. Поэтому
`BEGIN`/`COMMIT` внутри файла писать нельзя.

## 2. Таблицы

| Объект | Назначение | Важное |
|---|---|---|
| `roles` | роли пользователей | `admin`, `manager`; заполняется миграцией |
| `professions` | профессии сотрудников | заполняется миграцией (ТЗ 4.3.5) |
| `employees` | кадры | в систему не входят; `is_active` вместо удаления |
| `users` | учётные записи | `login UNIQUE`, `role_id`, `employee_id NOT NULL` |
| `discounts` | справочник скидок | `type` = `percent`/`fixed`, `value` |
| `clients` | гости | скидка и депозит — у гостя, не у карты |
| `cards` | оборотные карты | `uid` + `printed_number`, статусы `free`/`in_use`/`blocked`/`lost` |
| `rooms` | комнаты и зоны | `price_per_hour`, `min_minutes`, `rounding_minutes`, `capacity` |
| `services` | доп. услуги | категории `drinks`/`food`/`games`/`other` |
| `shifts` | смены | одна открытая на сотрудника, лимит 12 часов |
| `reservations` | брони | `EXCLUDE` не даёт пересечений активных броней комнаты |
| `visits` | визиты | не больше одного активного у гостя и у карты |
| `visit_services` | услуги в визите | снимок `service_name` и `price_at_moment`, `amount` — generated |
| `payments` | оплаты визита | `receipt_number UNIQUE`, постоплата |
| `audit_log` | журнал действий | `payload JSONB` |
| `settings` | настройки | key/value + значения по умолчанию |

## 3. Ключевые правила модели

- **Карта не привязана к гостю.** Связь существует только через активный
  визит; после закрытия карта снова `free` (Ф-31, Ф-32).
- **Скидка и депозит — у гостя.** `clients.discount_id`, `clients.deposit_amount`.
- **Один активный визит** на гостя и на карту — частичные `UNIQUE`-индексы.
- **Итог визита** проверяется CHECK: `total = time + services − discount`,
  `discount ≤ time`.
- **Услуга фиксирует название и цену** на момент добавления (И-9).
- **Брони** пересекаются только у неактивных: `EXCLUDE` с `WHERE status = 'active'`.
- **Смена**: `visits.shift_id NOT NULL`; открытая смена одна на пользователя.
- **Деньги** — `BIGINT` в копейках везде, включая `payments.amount`.

## 4. Инварианты: кто их держит

| Инвариант | Где проверяется |
|---|---|
| И-1…И-6, И-10, И-13, И-15 | **БД**: CHECK, UNIQUE, EXCLUDE |
| И-2 (итог) | **БД**: `visits_total_matches` |
| И-9 (цена и название услуги) | **БД**: `visit_services.service_name`, `price_at_moment` |
| И-7, И-8 | приложение: статусы карты и визита |
| И-11 (сумма платежей = итог) | приложение + QA-тесты |
| И-12 (цена комнаты при активном визите) | приложение |
| И-14 (закрытие смены с активными визитами) | приложение; в БД только `shift_id NOT NULL` |

Триггеров нет: правила, требующие межстрочных проверок, реализуются в сервисном
слое и покрываются тестами `qa-db`/`qa-backend`.

## 5. Соглашения

- Схема — `public`; префиксы в именах таблиц не используем.
- ID — `BIGINT GENERATED ALWAYS AS IDENTITY`.
- Деньги — `BIGINT` в копейках, `CHECK (>= 0)` где применимо.
- Время — `TIMESTAMPTZ`; хранение UTC.
- Статусы — `TEXT` + `CHECK`, без enum-типов.
- UID — `TEXT`, `CHECK (uid ~ '^[0-9A-F]{10}$')`, `UNIQUE`.
- `CHECK` пишем **inline в миграции**: `down` убирает их вместе с таблицей.
  `checks.sql` — наследие ERD-скрипта, в новой схеме не используется.
- Имена — `snake_case`, таблицы во множественном числе.
- `down`-миграция удаляет объекты в обратном порядке.

## 6. Что осталось за рамками схемы

- **Депозит** — только поле `clients.deposit_amount`, без истории операций (П2).
- **Возврат платежа** (Ф-61) не смоделирован: нужна либо обратная проводка,
  либо отдельная таблица возвратов.
- **`00002_init_sql_test.sql` и `checks.sql`** устарели: их место — `docs/erd/`,
  чтобы не путать с рабочей миграцией.
- **Частичная оплата** (Ф-57) поддержана структурой (`payments` — много строк),
  но сверка суммы остаётся на приложении.

## 7. Как проверять

`psql` не в `PATH`; на Windows бинарники лежат в
`C:\Program Files\PostgreSQL\18\bin`.

```powershell
$psql = "C:\Program Files\PostgreSQL\18\bin\psql.exe"
& $psql -h localhost -U postgres -d timecafe_test -v ON_ERROR_STOP=1 -f migrations/000001_init.up.sql
& $psql -h localhost -U postgres -d timecafe_test -v ON_ERROR_STOP=1 -f seeds/dev.sql
& $psql -h localhost -U postgres -d timecafe_test -v ON_ERROR_STOP=1 -f migrations/000001_init.down.sql
```

`seeds/dev.sql` идемпотентен: повторный запуск не создаёт дублей.
Тесты БД — в `tests/db/`, их пишет и поддерживает `qa-db`.

## 8. Как отвечать другим агентам

На вопрос «где лежит поле» отвечай точно:

```
visits.finished_at TIMESTAMPTZ NULL
  — migrations/000001_init.up.sql
  — заполняется при закрытии, CHECK visits_closed_has_end
```

Если факта нет в файлах — сначала посмотри `\d+ <table>` в живой БД, затем
скажи «в текущей схеме такого нет». Не выдумывай колонки.
