-- =====================================================================
-- UP 11.01: Скрипт 06 — дополнительный нагрузочный набор данных
-- Выполнять в базе service_center_db после 03_seed.sql.
-- Доводит число заказов до 10 000 и более (итого ~10 050),
-- позиции генерируются для каждого нового заказа (1–3 услуги).
-- Генерация выполняется SQL-запросами (generate_series).
-- Связи корректны: используются существующие devices/employees/services.
-- Маркер нагрузочных заказов: notes = 'UP_11_01 benchmark'.
-- =====================================================================

BEGIN;

SET search_path TO service_center, public;

-- ---------------------------------------------------------------------
-- 10 000 заказов с разными статусами, датами и исполнителями.
-- Распределение статусов: ~30% completed, ~30% accepted,
-- ~20% in_progress, ~20% cancelled.
-- ---------------------------------------------------------------------
INSERT INTO orders (device_id, employee_id, status, accepted_on,
                    planned_completion_on, completed_on, notes)
SELECT
    1 + ((100 + g) % 30),                       -- все 30 устройств
    1 + (g % 5),                                -- все 5 сотрудников
    CASE WHEN g % 10 < 3 THEN 'completed'
         WHEN g % 10 < 6 THEN 'accepted'
         WHEN g % 10 < 8 THEN 'in_progress'
         ELSE 'cancelled' END,
    CURRENT_DATE - (g % 1095),                  -- даты за ~3 года
    CURRENT_DATE - (g % 1095) + (3 + (g % 25)),
    CASE
        WHEN g % 10 < 3
            THEN CURRENT_DATE - (g % 1095) + (2 + (g % 10))
        ELSE NULL
    END,
    'UP_11_01 benchmark'
FROM generate_series(1, 10000) AS g;

-- ---------------------------------------------------------------------
-- Позиции для нагрузочных заказов: 1–3 услуги на заказ (20 000 строк).
-- Услуги внутри заказа различны -> UNIQUE(order_id, service_id) соблюдён.
-- ---------------------------------------------------------------------
INSERT INTO order_items (order_id, service_id, quantity, unit_price)
SELECT
    o.order_id,
    1 + ((o.order_id * 7 + k * 3) % 10),
    1 + ((o.order_id + k) % 3),
    s.price
FROM orders o
CROSS JOIN LATERAL generate_series(1, 1 + (o.order_id % 3)) AS k
JOIN services s
    ON s.service_id = 1 + ((o.order_id * 7 + k * 3) % 10)
WHERE o.notes = 'UP_11_01 benchmark'
ORDER BY o.order_id, k;

COMMIT;

-- ---------------------------------------------------------------------
-- Контроль:
--   SELECT COUNT(*) FROM orders;        -- >= 10050
--   SELECT COUNT(*) FROM order_items;   -- 20100
--   SELECT status, COUNT(*) FROM orders GROUP BY status;
-- ---------------------------------------------------------------------
