-- =====================================================================
-- UP 11.01: Скрипт 05 — изменение данных и транзакции D01–D04
-- Выполнять в базе service_center_db (psql).
-- Основной набор данных не разрушается: изменения выполняются
-- над отдельной тестовой записью заказа, которая в D03 удаляется.
-- Тестовый заказ помечается notes = 'UP_11_01 test order'.
-- =====================================================================

SET search_path TO service_center, public;

-- ---------------------------------------------------------------------
-- D01. Создать заказ и связанные позиции услуг в одной транзакции
--      с COMMIT. Заказ ссылается на существующие устройство и
--      сотрудника; две позиции — на разные услуги.
-- ---------------------------------------------------------------------
BEGIN;

INSERT INTO orders (device_id, employee_id, status, accepted_on,
                    planned_completion_on, notes)
VALUES (
    (SELECT device_id FROM devices ORDER BY device_id LIMIT 1),
    (SELECT employee_id FROM employees ORDER BY employee_id LIMIT 1),
    'accepted',
    CURRENT_DATE,
    CURRENT_DATE + 7,
    'UP_11_01 test order'
)
RETURNING order_id;

-- Позиции заказа: подставляем order_id созданного заказа
INSERT INTO order_items (order_id, service_id, quantity, unit_price)
SELECT
    o.order_id,
    s.service_id,
    1,
    s.price
FROM orders o
CROSS JOIN LATERAL (
    SELECT service_id, price
    FROM services
    WHERE service_id IN (
        (SELECT MIN(service_id) FROM services),
        (SELECT MAX(service_id) FROM services)
    )
    ORDER BY service_id
    LIMIT 2
) s
WHERE o.notes = 'UP_11_01 test order'
  AND NOT EXISTS (
      SELECT 1 FROM order_items oi
      WHERE oi.order_id = o.order_id AND oi.service_id = s.service_id
  );

COMMIT;

-- Контроль: заказ и его позиции сохранены
SELECT o.order_id, o.status, oi.service_id, oi.quantity, oi.unit_price
FROM orders o
LEFT JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.notes = 'UP_11_01 test order'
ORDER BY oi.order_item_id;

-- ---------------------------------------------------------------------
-- D02. Изменить статус заказа и поля, связанные с завершением:
--      accepted -> completed, проставить completed_on.
-- ---------------------------------------------------------------------
BEGIN;

UPDATE orders
SET status       = 'completed',
    completed_on = CURRENT_DATE,
    planned_completion_on = CURRENT_DATE,
    notes        = 'UP_11_01 test order (completed)'
WHERE notes LIKE 'UP_11_01 test order%'
RETURNING order_id, status, completed_on;

COMMIT;

-- ---------------------------------------------------------------------
-- D03. Удалить специально добавленную тестовую запись.
--      Удаление заказа каскадно удаляет его позиции
--      (FK order_items.order_id ON DELETE CASCADE) —
--      ссылочная целостность сохраняется.
-- ---------------------------------------------------------------------
BEGIN;

DELETE FROM orders
WHERE notes LIKE 'UP_11_01 test order%'
RETURNING order_id;

COMMIT;

-- Контроль: тестовый заказ и позиции удалены
SELECT COUNT(*) AS remaining_test_orders
FROM orders
WHERE notes LIKE 'UP_11_01 test order%';

SELECT COUNT(*) AS orphan_items
FROM order_items oi
LEFT JOIN orders o ON o.order_id = oi.order_id
WHERE o.order_id IS NULL;

-- ---------------------------------------------------------------------
-- D04. Изменение в транзакции с ROLLBACK:
--      данные должны остаться без изменений.
-- ---------------------------------------------------------------------
BEGIN;

-- Временно "портим" заметку первого заказа
UPDATE orders
SET notes = COALESCE(notes, '') || ' [ROLLBACK TEST]'
WHERE order_id = (SELECT MIN(order_id) FROM orders);

-- Показываем, что внутри транзакции изменение видно
SELECT order_id, notes
FROM orders
WHERE order_id = (SELECT MIN(order_id) FROM orders);

ROLLBACK;

-- Контроль после отката: заметка вернулась к исходному виду
SELECT order_id, notes
FROM orders
WHERE order_id = (SELECT MIN(order_id) FROM orders);

-- =====================================================================
-- Итог: основной набор (50 заказов, 100 позиций) не изменён.
-- Проверка: SELECT COUNT(*) FROM orders; -- 50
--           SELECT COUNT(*) FROM order_items; -- 100
-- =====================================================================
