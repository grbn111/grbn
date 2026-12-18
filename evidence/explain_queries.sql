SET search_path TO service_center, public;

\qecho '=== QUERY A (Q08): overdue orders — status + planned_completion_on ==='
EXPLAIN (ANALYZE, BUFFERS)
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

\qecho ''
\qecho '=== QUERY B (Q03 filtered): orders of device_id = 7 ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    o.order_id,
    o.accepted_on,
    o.status,
    c.full_name AS client_name,
    d.brand || ' ' || d.model AS device,
    e.full_name AS employee_name
FROM orders o
JOIN devices   d ON d.device_id   = o.device_id
JOIN clients   c ON c.client_id   = d.client_id
JOIN employees e ON e.employee_id = o.employee_id
WHERE o.device_id = 7
ORDER BY o.accepted_on DESC;
