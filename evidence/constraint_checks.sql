-- =====================================================================
-- UP 11.01: негативные проверки ограничений (A03, A04).
-- Выполнять в service_center_db после 03_seed.sql, без ON_ERROR_STOP:
-- каждая команда ДОЛЖНА завершиться ошибкой. Все проверки изолированы
-- в транзакциях с ROLLBACK, данные не изменяются.
-- =====================================================================
SET search_path TO service_center, public;

\qecho '--- N01 (A03): заказ с несуществующим устройством'
BEGIN;
INSERT INTO orders (device_id, employee_id) VALUES (999999, 1);
ROLLBACK;

\qecho '--- N02 (A03): устройство несуществующего клиента'
BEGIN;
INSERT INTO devices (client_id, device_type, brand, model, serial_number)
VALUES (999999, 'laptop', 'Test', 'Test', 'TEST-N02');
ROLLBACK;

\qecho '--- N03 (A04): дубликат телефона клиента (UNIQUE)'
BEGIN;
INSERT INTO clients (full_name, phone) VALUES ('Тестовый Клиент', '+79000000001');
ROLLBACK;

\qecho '--- N04 (A04): повтор услуги в одном заказе (UNIQUE)'
BEGIN;
INSERT INTO order_items (order_id, service_id, quantity, unit_price)
SELECT order_id, service_id, 1, unit_price FROM order_items ORDER BY order_item_id LIMIT 1;
ROLLBACK;

\qecho '--- N05 (A04): недопустимый статус заказа (CHECK)'
BEGIN;
INSERT INTO orders (device_id, employee_id, status) VALUES (1, 1, 'unknown');
ROLLBACK;

\qecho '--- N06 (A04): завершённый заказ без фактической даты (CHECK)'
BEGIN;
INSERT INTO orders (device_id, employee_id, status) VALUES (1, 1, 'completed');
ROLLBACK;

\qecho '--- N07 (A04): завершение раньше даты приёма (CHECK)'
BEGIN;
INSERT INTO orders (device_id, employee_id, status, accepted_on, completed_on)
VALUES (1, 1, 'completed', CURRENT_DATE, CURRENT_DATE - 1);
ROLLBACK;

\qecho '--- N08 (A04): нулевое количество в позиции (CHECK)'
BEGIN;
UPDATE order_items SET quantity = 0 WHERE order_item_id = 1;
ROLLBACK;

\qecho '--- N09 (A04): отрицательная цена услуги (CHECK)'
BEGIN;
UPDATE services SET price = -1 WHERE service_id = 1;
ROLLBACK;

\qecho '--- N10 (A04): клиент без ФИО (NOT NULL)'
BEGIN;
INSERT INTO clients (full_name, phone) VALUES (NULL, '+79999999999');
ROLLBACK;

\qecho '--- N11: удаление клиента, у которого есть устройства (RESTRICT)'
BEGIN;
DELETE FROM clients WHERE client_id = 1;
ROLLBACK;
