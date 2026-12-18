BEGIN;

SET search_path TO service_center, public;

CREATE INDEX idx_orders_device_id
    ON orders (device_id);

COMMENT ON INDEX idx_orders_device_id IS
    'I01: ускоряет JOIN orders->devices и выборку заказов по device_id';

CREATE INDEX idx_orders_accepted_on
    ON orders (accepted_on);

COMMENT ON INDEX idx_orders_accepted_on IS
    'I02: ускоряет выборку заказов по дате приёма (период, помесячная сводка)';

CREATE INDEX idx_orders_status_planned
    ON orders (status, planned_completion_on);

COMMENT ON INDEX idx_orders_status_planned IS
    'I03: составной индекс для Q08 — статус + плановая дата завершения';

COMMIT;

-- Обновить статистику после создания индексов
ANALYZE service_center.orders;
ANALYZE service_center.order_items;
