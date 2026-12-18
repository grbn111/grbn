-- Сводка состояния базы: сверка оригинала и восстановленной копии (A12).
\qecho '--- Количество записей'
SELECT 'clients' AS table_name, COUNT(*) AS rows FROM service_center.clients
UNION ALL SELECT 'employees', COUNT(*) FROM service_center.employees
UNION ALL SELECT 'devices', COUNT(*) FROM service_center.devices
UNION ALL SELECT 'services', COUNT(*) FROM service_center.services
UNION ALL SELECT 'orders', COUNT(*) FROM service_center.orders
UNION ALL SELECT 'order_items', COUNT(*) FROM service_center.order_items;
\qecho '--- Ограничения по типам (p - PK, f - FK, u - UNIQUE, c - CHECK)'
SELECT contype, COUNT(*) FROM pg_constraint
WHERE connamespace = 'service_center'::regnamespace AND contype IN ('p','f','u','c')
GROUP BY contype ORDER BY contype;
\qecho '--- Индексы'
SELECT tablename, indexname FROM pg_indexes
WHERE schemaname = 'service_center' ORDER BY tablename, indexname;
\qecho '--- Контрольная сумма данных заказов и позиций'
SELECT md5(string_agg(o::text, '|' ORDER BY order_id)) AS orders_md5 FROM service_center.orders o;
SELECT md5(string_agg(i::text, '|' ORDER BY order_item_id)) AS items_md5 FROM service_center.order_items i;
