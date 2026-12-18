BEGIN;

SET search_path TO service_center, public;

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
