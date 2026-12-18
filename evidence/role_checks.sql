-- =====================================================================
-- UP 11.01: проверки прав (A10, A11). Один и тот же файл выполняется
-- отдельными подключениями под sc_operator и sc_observer, без
-- ON_ERROR_STOP. Изменения отменяются ROLLBACK.
-- =====================================================================
SET search_path TO service_center;

\qecho '--- R00: текущая роль'
SELECT current_user;
\qecho '--- R01: SELECT orders'
SELECT COUNT(*) FROM orders;
\qecho '--- R02: INSERT orders + order_items'
BEGIN;
INSERT INTO orders (device_id, employee_id, notes) VALUES (1, 1, 'UP_11_01 role test');
INSERT INTO order_items (order_id, service_id, quantity, unit_price) VALUES (1, 10, 1, 900);
ROLLBACK;
\qecho '--- R03: UPDATE orders'
BEGIN;
UPDATE orders SET notes = 'role test' WHERE order_id = 1;
ROLLBACK;
\qecho '--- R04: DELETE orders'
BEGIN;
DELETE FROM orders WHERE order_id = 1;
ROLLBACK;
\qecho '--- R05: INSERT services (справочник)'
BEGIN;
INSERT INTO services (name, category, price) VALUES ('Тест', 'other', 1);
ROLLBACK;
\qecho '--- R06: UPDATE clients (справочник)'
BEGIN;
UPDATE clients SET full_name = 'Тест' WHERE client_id = 1;
ROLLBACK;
\qecho '--- R07: CREATE TABLE'
BEGIN;
CREATE TABLE service_center.role_test (id INT);
ROLLBACK;
\qecho '--- R08: CREATE TEMP TABLE'
BEGIN;
CREATE TEMP TABLE role_test (id INT);
ROLLBACK;
\qecho '--- R09: CREATE ROLE'
BEGIN;
CREATE ROLE sc_role_test;
ROLLBACK;
