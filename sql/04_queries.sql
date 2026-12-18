-- =====================================================================
-- UP 11.01: Скрипт 04 — обязательные запросы выборки Q01–Q10
-- Выполнять в базе service_center_db.
-- Каждый запрос снабжён комментарием о назначении.
-- "Заданный период" реализован относительно CURRENT_DATE —
-- для другого периода измените границы BETWEEN.
-- =====================================================================

SET search_path TO service_center, public;

-- ---------------------------------------------------------------------
-- Q01. Активные заказы (принятые и выполняемые) за заданный период
--      с сортировкой по дате приёма. Средства: WHERE, ORDER BY.
-- ---------------------------------------------------------------------
SELECT
    o.order_id,
    o.accepted_on,
    o.planned_completion_on,
    o.status,
    e.full_name AS responsible_employee
FROM orders o
JOIN employees e ON e.employee_id = o.employee_id
WHERE o.status IN ('accepted', 'in_progress')
  AND o.accepted_on BETWEEN CURRENT_DATE - 180 AND CURRENT_DATE
ORDER BY o.accepted_on;

-- ---------------------------------------------------------------------
-- Q02. Поиск клиента или устройства по части имени/наименования.
--      Средства: ILIKE, UNION ALL.
-- ---------------------------------------------------------------------
SELECT 'client' AS entity_type,
       c.client_id AS entity_id,
       c.full_name AS label,
       c.phone
FROM clients c
WHERE c.full_name ILIKE '%иван%'          -- часть ФИО клиента
UNION ALL
SELECT 'device' AS entity_type,
       d.device_id AS entity_id,
       d.brand || ' ' || d.model AS label,
       cl.phone
FROM devices d
JOIN clients cl ON cl.client_id = d.client_id
WHERE d.brand ILIKE '%samsung%'           -- часть бренда
   OR d.model ILIKE '%note%';             -- часть модели

-- ---------------------------------------------------------------------
-- Q03. Заказы с данными клиента, устройства и ответственного сотрудника.
--      Средства: JOIN четырёх таблиц.
-- ---------------------------------------------------------------------
SELECT
    o.order_id,
    o.accepted_on,
    o.status,
    c.full_name  AS client_name,
    c.phone      AS client_phone,
    d.brand || ' ' || d.model AS device,
    e.full_name  AS employee_name,
    e.position   AS employee_position
FROM orders o
JOIN devices   d ON d.device_id   = o.device_id
JOIN clients   c ON c.client_id   = d.client_id
JOIN employees e ON e.employee_id = o.employee_id
ORDER BY o.order_id;

-- ---------------------------------------------------------------------
-- Q04. Все клиенты, включая не имеющих заказов, с количеством заказов.
--      Средства: LEFT JOIN (дважды), COUNT, GROUP BY.
-- ---------------------------------------------------------------------
SELECT
    c.client_id,
    c.full_name,
    c.phone,
    COUNT(DISTINCT o.order_id) AS orders_count
FROM clients c
LEFT JOIN devices d ON d.client_id = c.client_id
LEFT JOIN orders  o ON o.device_id = d.device_id
GROUP BY c.client_id, c.full_name, c.phone
ORDER BY c.client_id;

-- ---------------------------------------------------------------------
-- Q05. Стоимость каждого заказа: SUM(quantity * unit_price).
--      Средства: JOIN, SUM, GROUP BY.
-- ---------------------------------------------------------------------
SELECT
    o.order_id,
    o.status,
    COUNT(oi.order_item_id)              AS items_count,
    SUM(oi.quantity * oi.unit_price)     AS total_cost
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id, o.status
ORDER BY o.order_id;

-- ---------------------------------------------------------------------
-- Q06. Сотрудники, обработавшие не менее 2 завершённых заказов.
--      Средства: WHERE по статусу, GROUP BY, HAVING.
-- ---------------------------------------------------------------------
SELECT
    e.employee_id,
    e.full_name,
    e.position,
    COUNT(o.order_id) AS completed_orders
FROM employees e
JOIN orders o ON o.employee_id = e.employee_id
WHERE o.status = 'completed'
GROUP BY e.employee_id, e.full_name, e.position
HAVING COUNT(o.order_id) >= 2
ORDER BY completed_orders DESC, e.full_name;

-- ---------------------------------------------------------------------
-- Q07. Заказы, стоимость которых превышает среднюю стоимость заказов
--      с позициями. Средства: CTE, агрегирование, сравнение.
-- ---------------------------------------------------------------------
WITH order_costs AS (
    SELECT
        o.order_id,
        o.status,
        o.accepted_on,
        SUM(oi.quantity * oi.unit_price) AS total_cost
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    GROUP BY o.order_id, o.status, o.accepted_on
),
avg_cost AS (
    SELECT AVG(total_cost) AS avg_total
    FROM order_costs
)
SELECT
    oc.order_id,
    oc.accepted_on,
    oc.status,
    oc.total_cost,
    ac.avg_total AS average_cost
FROM order_costs oc
CROSS JOIN avg_cost ac
WHERE oc.total_cost > ac.avg_total
ORDER BY oc.total_cost DESC;

-- ---------------------------------------------------------------------
-- Q08. Просроченные незавершённые заказы.
--      Статус accepted/in_progress и плановая дата в прошлом.
--      Средства: сравнение дат, фильтрация по статусу.
-- ---------------------------------------------------------------------
SELECT
    o.order_id,
    o.accepted_on,
    o.planned_completion_on,
    CURRENT_DATE - o.planned_completion_on AS days_overdue,
    o.status,
    e.full_name AS employee_name,
    d.brand || ' ' || d.model AS device
FROM orders o
JOIN devices   d ON d.device_id   = o.device_id
JOIN employees e ON e.employee_id = o.employee_id
WHERE o.status IN ('accepted', 'in_progress')
  AND o.planned_completion_on < CURRENT_DATE
ORDER BY o.planned_completion_on;

-- ---------------------------------------------------------------------
-- Q09. Наиболее востребованные услуги (топ-5 по количеству).
--      Средства: JOIN, GROUP BY, ORDER BY, LIMIT.
-- ---------------------------------------------------------------------
SELECT
    s.service_id,
    s.name,
    s.category,
    SUM(oi.quantity)        AS total_quantity,
    COUNT(DISTINCT oi.order_id) AS orders_count
FROM services s
JOIN order_items oi ON oi.service_id = s.service_id
GROUP BY s.service_id, s.name, s.category
ORDER BY total_quantity DESC, s.name
LIMIT 5;

-- ---------------------------------------------------------------------
-- Q10. Сводка по заказам за выбранный месяц: количество по статусам
--      и стоимость завершённых заказов. Средства: агрегирование,
--      FILTER. По умолчанию — предыдущий полный месяц.
-- ---------------------------------------------------------------------
WITH month_orders AS (
    SELECT o.order_id, o.status
    FROM orders o
    WHERE date_trunc('month', o.accepted_on)
          = date_trunc('month', CURRENT_DATE) - INTERVAL '1 month'  -- выбранный месяц
),
month_costs AS (
    SELECT oi.order_id, SUM(oi.quantity * oi.unit_price) AS total_cost
    FROM order_items oi
    JOIN month_orders mo ON mo.order_id = oi.order_id
    WHERE mo.status = 'completed'
    GROUP BY oi.order_id
)
SELECT
    (date_trunc('month', CURRENT_DATE) - INTERVAL '1 month')::date AS month,
    COUNT(*) FILTER (WHERE mo.status = 'accepted')   AS accepted_cnt,
    COUNT(*) FILTER (WHERE mo.status = 'in_progress') AS in_progress_cnt,
    COUNT(*) FILTER (WHERE mo.status = 'completed')  AS completed_cnt,
    COUNT(*) FILTER (WHERE mo.status = 'cancelled')  AS cancelled_cnt,
    COUNT(*)                                        AS total_orders,
    COALESCE((SELECT SUM(total_cost) FROM month_costs), 0) AS completed_cost
FROM month_orders mo
GROUP BY 1;

-- ---------------------------------------------------------------------
-- Дополнительно: общая стоимость каждого заказа наглядно (для Q05)
-- ---------------------------------------------------------------------
-- SELECT order_id, SUM(quantity * unit_price) AS cost
-- FROM order_items GROUP BY order_id ORDER BY cost DESC LIMIT 10;
-- ---------------------------------------------------------------------
