# UP 11.01 — База данных сервисного центра (PostgreSQL)

Учебная практика: проектирование, реализация, наполнение, оптимизация
и защита реляционной базы данных сервисного центра.

## Состав проекта

```
UP_11_01_Гребенюк/
├── README.md                  — этот файл
├── design/
│   ├── erd.png                — ER-диаграмма базы данных
│   └── data_dictionary.md     — словарь данных
├── sql/
│   ├── 01_create_database.sql — создание базы service_center_db
│   ├── 02_schema.sql          — схема service_center и 6 таблиц
│   ├── 03_seed.sql            — демонстрационные данные (50 заказов)
│   ├── 04_queries.sql         — обязательные запросы Q01–Q10
│   ├── 05_dml_transactions.sql— транзакции D01–D04
│   ├── 06_benchmark_data.sql  — нагрузочный набор (10 000 заказов)
│   ├── 07_indexes.sql         — индексы I01–I03
│   └── 08_roles.sql           — роли и права доступа
├── evidence/
│   ├── explain_queries.sql    — запросы для EXPLAIN (ANALYZE, BUFFERS)
│   ├── plans_before.txt       — планы до создания индексов
│   ├── plans_after.txt        — планы после создания индексов
│   ├── queries_results.txt    — результаты Q01–Q10
│   ├── dml_results.txt        — результаты D01–D04
│   ├── constraint_checks.*    — негативные проверки ограничений
│   ├── role_checks*           — проверки прав под двумя ролями
│   ├── db_summary.sql         — сводка для сверки копии
│   ├── restore_check.txt      — сверка восстановленной копии
│   └── acceptance.md          — таблица проверок A01–A13
├── backup/
│   └── database.dump          — резервная копия (pg_dump -Fc)
└── report/                    — отчёт сдаётся отдельно, в репозиторий не входит
```

## Параметры базы

| Параметр | Значение |
|---|---|
| СУБД | PostgreSQL 17.6 (x86_64-windows) |
| База данных | `service_center_db` |
| Схема | `service_center` |
| Кодировка | UTF8, провайдер локали ICU (ru-RU) |
| Таблиц | 6 (clients, employees, devices, services, orders, order_items) |
| Связи | 1:N и M:N (order_items — реализация M:N) |
| Нормализация | 3НФ |

## Порядок развёртывания

Требования: локальный экземпляр PostgreSQL ≥ 15 со сборкой ICU (проверено на 17.6), клиент `psql`.
Полномочия: создание БД и ролей — пользователь с правом CREATEDB
(в учебной среде — суперпользователь `postgres`).

```powershell
# 1. Переменные окружения (подставьте свои значения)
$env:PGHOST="127.0.0.1"; $env:PGPORT="5432"
$env:PGUSER="postgres";  $env:PGPASSWORD="<пароль>"
$env:PGCLIENTENCODING="UTF8"

# 2. Создать базу (выполняется в служебной базе postgres, вне транзакции)
psql -d postgres -f sql/01_create_database.sql

# 3. Схема и таблицы
psql -d service_center_db -f sql/02_schema.sql

# 4. Демонстрационные данные
psql -d service_center_db -f sql/03_seed.sql

# 5. Запросы Q01–Q10 (проверка выборок)
psql -d service_center_db -f sql/04_queries.sql

# 6. Транзакции D01–D04
psql -d service_center_db -f sql/05_dml_transactions.sql

# 7. Нагрузочный набор (доводит заказы до 10 000+)
psql -d service_center_db -f sql/06_benchmark_data.sql

# 8. >>> Контрольная точка: снять планы ДО индексов <<<
psql -d service_center_db -c "ANALYZE service_center.orders; ANALYZE service_center.order_items;"
psql -d service_center_db -f evidence/explain_queries.sql -o evidence/plans_before.txt

# Планы снимаются повторным запуском (2–3 раза), чтобы данные были в кэше

# 9. Индексы и повторный ANALYZE
psql -d service_center_db -f sql/07_indexes.sql

# 10. >>> Снять планы ПОСЛЕ индексов <<<
psql -d service_center_db -f evidence/explain_queries.sql -o evidence/plans_after.txt

# 11. Роли (пароли задаются отдельно, см. ниже)
psql -d service_center_db -f sql/08_roles.sql
psql -d service_center_db -c "ALTER ROLE sc_operator PASSWORD '<локальный-пароль>';"
psql -d service_center_db -c "ALTER ROLE sc_observer PASSWORD '<локальный-пароль>';"
```

## Роли и пароли

Пароли **не хранятся** в репозитории (требование ТЗ). Они назначаются
локально после выполнения `08_roles.sql`:

```sql
ALTER ROLE sc_operator PASSWORD '...';  -- оператор: SELECT + INSERT/UPDATE заказов
ALTER ROLE sc_observer PASSWORD '...';  -- наблюдатель: только SELECT
```

Проверка прав — отдельными подключениями `psql -U sc_operator` /
`psql -U sc_observer` (см. `evidence/acceptance.md`).

Негативные проверки выполняются отдельно от развёртывания и не меняют данные:

```powershell
psql -d service_center_db -f evidence/constraint_checks.sql
psql -U sc_operator -d service_center_db -f evidence/role_checks.sql
psql -U sc_observer -d service_center_db -f evidence/role_checks.sql
```

## Резервное копирование и восстановление

Создание копии:

```powershell
pg_dump -h 127.0.0.1 -U postgres -d service_center_db -Fc -f backup/database.dump
```

Восстановление в отдельную базу (оригинал не изменяется):

```powershell
createdb -h 127.0.0.1 -U postgres restore_test   # нужно право CREATEDB
pg_restore -h 127.0.0.1 -U postgres -d restore_test backup/database.dump
psql -d restore_test -c "SELECT COUNT(*) FROM service_center.orders;"
```

Скрипт ролей (`08_roles.sql`) хранится отдельно от дампа: при
восстановлении на другом экземпляре роли создаются заново,
пароли назначаются локально. Если ролей ещё нет, добавьте к `pg_restore`
ключ `--no-privileges`, затем выполните `08_roles.sql` (в скрипте указана
база `service_center_db`).

## Объёмы данных

| Объект | Демонстрационный набор | Нагрузочный итог |
|---|---|---|
| clients | 20 | 20 |
| employees | 5 | 5 |
| devices | 30 | 30 |
| services | 10 | 10 |
| orders | 50 | 10 050 |
| order_items | 100 | 20 100 |
