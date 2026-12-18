-- =====================================================================
-- UP 11.01: Скрипт 08 — роли и разграничение прав доступа
-- Выполнять в базе service_center_db от имени владельца (postgres).
--
-- ВАЖНО: пароли ролям назначаются ОТДЕЛЬНО локально и НЕ хранятся
-- в этом файле, README и резервной копии. Порядок назначения паролей:
--   ALTER ROLE sc_operator PASSWORD '...';  -- задать локально
--   ALTER ROLE sc_observer PASSWORD '...';  -- задать локально
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- Создание двух прикладных ролей.
-- Без паролей в скрипте — они задаются администратором локально.
-- ---------------------------------------------------------------------
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sc_operator') THEN
        CREATE ROLE sc_operator LOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sc_observer') THEN
        CREATE ROLE sc_observer LOGIN;
    END IF;
END
$$;

-- ---------------------------------------------------------------------
-- Отзыв прав у PUBLIC в пределах базы и схемы (если они были)
-- ---------------------------------------------------------------------
REVOKE ALL ON DATABASE service_center_db FROM PUBLIC;  -- CONNECT и TEMPORARY
REVOKE ALL ON SCHEMA service_center FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA service_center FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA service_center FROM PUBLIC;

-- ---------------------------------------------------------------------
-- Права роли sc_operator (оператор):
-- подключение, USAGE схемы, SELECT всех таблиц,
-- INSERT/UPDATE заказов и их позиций, USAGE последовательностей.
-- ---------------------------------------------------------------------
GRANT CONNECT ON DATABASE service_center_db TO sc_operator;
GRANT USAGE ON SCHEMA service_center TO sc_operator;
GRANT SELECT ON ALL TABLES IN SCHEMA service_center TO sc_operator;
GRANT INSERT, UPDATE ON service_center.orders TO sc_operator;
GRANT INSERT, UPDATE ON service_center.order_items TO sc_operator;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA service_center TO sc_operator;

-- ---------------------------------------------------------------------
-- Права роли sc_observer (наблюдатель):
-- только подключение, USAGE схемы и SELECT всех таблиц.
-- ---------------------------------------------------------------------
GRANT CONNECT ON DATABASE service_center_db TO sc_observer;
GRANT USAGE ON SCHEMA service_center TO sc_observer;
GRANT SELECT ON ALL TABLES IN SCHEMA service_center TO sc_observer;

COMMIT;

-- ---------------------------------------------------------------------
-- Проверки (выполняются отдельными подключениями под каждой ролью):
--   psql -U sc_operator -d service_center_db
--   psql -U sc_observer -d service_center_db
-- Ожидается:
--   оператор:  SELECT — да; INSERT/UPDATE orders,order_items — да;
--              DELETE, DDL, изменение справочников — отказ.
--   наблюдатель: SELECT — да; любые изменения — отказ.
-- ---------------------------------------------------------------------
