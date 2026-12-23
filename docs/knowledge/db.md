# База данных TimeCafe

Владелец раздела — агент `db`. Здесь **карта** схемы и правил, а не копия
DDL: точные колонки всегда смотри в миграциях.

## 1. Источники схемы

| Файл | Роль | Применяет раннер? |
|---|---|---|
| `migrations/00002_init_sql_test.sql` | **актуальная модель** (ERD из pgAdmin) | нет |
| `migrations/000001_init.up.sql` + `.down.sql` | рабочая миграция — копия `00002` в `timecafeschema` | **да** |
| `migrations/checks.sql` | CHECK-ограничения для `timecafeschema`, идемпотентные | нет |

Раннер [`internal/db/migrate.go`](../../internal/db/migrate.go) берёт только
`*.up.sql`, сортирует по имени и оборачивает каждый файл в транзакцию. Поэтому
`BEGIN`/`COMMIT` внутри файла писать нельзя.

`000001` отличается от `00002` тем, без чего он не применится: добавлен
`CREATE SCHEMA timecafeschema`, убраны `BEGIN/END` и `NOT VALID`, FK создаются
идемпотентно, добавлены значения справочников. Плюс правки задачи #13:
`cards.card_number` — `text` + `UNIQUE`, `rooms.room_persons` — `NOT NULL`,
`shifts.shift_end` — nullable (открытая смена), индексы по всем FK-колонкам,
комментарии к денежным колонкам.

## 2. Таблицы (схема `timecafeschema`)

| Объект | Назначение | Замечание |
|---|---|---|
| `discounts` | скидки | `discount_value_percent` 0…100 |
| `cards` | карты | `card_number text` (10 цифр), `UNIQUE`, скидка висит на карте |
| `statuses` | статусы визита | `active`, `closed`, `canceled` |
| `extraservices` | доп. услуги | `extraservice_price bigint` — копейки |
| `rooms` | комнаты | `room_price bigint` — копейки; `room_persons NOT NULL > 0` |
| `professions` | профессии | справочник |
| `employees` | сотрудники | кадры, в систему не входят |
| `roles` | роли | `admin`, `manager` |
| `users` | учётные записи | `user_login`, `user_role_id`, `user_employee_id` |
| `shifts` | смены | `shift_end` nullable — открытая смена |
| `visits` | визиты | `visit_final_cost bigint` — копейки; `visit_end > visit_start` |
| `reservations` | брони | гость текстом, без статусов |
| `visits_extraservices` | услуги в визите | `quantity > 0`, `price_at_adding_moment bigint` — копейки |

## 3. Справочники

Заполняются миграцией (в `00002` данных нет, без них FK `NOT NULL` не дают
вставить ни визит, ни учётку):

| Таблица | Значения |
|---|---|
| `statuses` | `active`, `closed`, `canceled` |
| `roles` | `admin`, `manager` |
| `professions` | `Управляющий`, `Администратор` |

## 4. Соглашения

- Схема — `timecafeschema`; `public` не используется.
- Имена — как в `00002`: с префиксами (`user_login`, `visit_status`).
- ID — `integer GENERATED ALWAYS AS IDENTITY` (по ТЗ нужен `BIGINT`, см. замечания).
- Деньги — `BIGINT` в копейках (`room_price`, `extraservice_price`,
  `visit_final_cost`, `visit_extraservice_price_at_adding_moment`); в
  миграции на этих колонках стоит `COMMENT ... 'копейки'`.
- Время — `TIMESTAMPTZ`; хранение UTC.
- `CHECK` — в `migrations/checks.sql`, не в `CREATE TABLE`;
  накладываются командой `make checks` (идемпотентно).
- Индексы — по всем FK-колонкам (`idx_<таблица>_<колонка>`);
  `cards.card_number` — `UNIQUE`.
- `down`-миграция удаляет таблицы в обратном порядке и саму схему.

## 5. Расхождения с ТЗ

Модель `00002` отстаёт от ТЗ v2.0: нет сущности гостя, платежей, аудита и
настроек, скидка на карте, цены без правил округления. Полный список с
приоритетами — [`erd-remarks.md`](erd-remarks.md).

В задаче #13 уже закрыты: индексы по FK-колонкам, CHECK-ограничения
(`discounts`, цены, даты, `room_persons`, имена/логины), `card_number text`
с `UNIQUE`, `shift_end` nullable, комментарии к денежным колонкам.

## 6. Как проверять

`psql` не в `PATH`; на Windows бинарники лежат в
`C:\Program Files\PostgreSQL\18\bin`.

```powershell
$psql = "C:\Program Files\PostgreSQL\18\bin\psql.exe"
& $psql -h localhost -U postgres -d timecafe_test -v ON_ERROR_STOP=1 -f migrations/000001_init.up.sql
& $psql -h localhost -U postgres -d timecafe_test -v ON_ERROR_STOP=1 -f migrations/checks.sql
& $psql -h localhost -U postgres -d timecafe_test -v ON_ERROR_STOP=1 -f migrations/checks.sql  # повторно
& $psql -h localhost -U postgres -d timecafe_test -v ON_ERROR_STOP=1 -f seeds/dev.sql
& $psql -h localhost -U postgres -d timecafe_test -v ON_ERROR_STOP=1 -f migrations/000001_init.down.sql
```

`checks.sql` и `seeds/dev.sql` идемпотентны: повторный запуск не создаёт
дублей и не падает. Тесты БД — в `tests/db/`, их пишет и поддерживает `qa-db`.

## 7. Как отвечать другим агентам

На вопрос «где лежит поле» отвечай точно:

```
visits.visit_final_cost BIGINT NULL
  — migrations/000001_init.up.sql
  — итог визита; в ТЗ заменяется на payments
```

Если факта нет в файлах — сначала посмотри `\d+ <table>` в живой БД, затем
скажи «в текущей схеме такого нет». Не выдумывай колонки.
