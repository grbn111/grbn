BEGIN;

SET search_path TO service_center, public;

INSERT INTO employees (full_name, position, phone, hired_on, is_active) VALUES
    ('Соколова Анна Павловна',   'Старший мастер',   '+79110000001', DATE '2021-03-15', TRUE),
    ('Волков Дмитрий Игоревич',  'Мастер по ремонту','+79110000002', DATE '2022-06-01', TRUE),
    ('Морозова Елена Сергеевна', 'Инженер',         '+79110000003', DATE '2023-01-10', TRUE),
    ('Лебедев Артём Николаевич', 'Техник',          '+79110000004', DATE '2023-09-20', TRUE),
    ('Кузнецова Мария Олеговна', 'Приёмщик',        '+79110000005', DATE '2024-02-05', TRUE);

INSERT INTO services (name, description, category, price, is_active) VALUES
    ('Диагностика устройства',        'Полная проверка неисправности',        'diagnostics',  500.00,  TRUE),
    ('Замена экрана смартфона',       'Оригинальный дисплейный модуль',       'repair',      4500.00,  TRUE),
    ('Замена аккумулятора',           'Аккумулятор с работой по замене',     'repair',      1800.00,  TRUE),
    ('Чистка ноутбука от пыли',       'Разборка, чистка, замена термопасты', 'maintenance', 1200.00,  TRUE),
    ('Установка ОС и драйверов',      'Windows/Linux + драйверы',             'software',    1500.00,  TRUE),
    ('Восстановление данных',         'Восстановление с накопителей',        'software',    2500.00,  TRUE),
    ('Ремонт материнской платы',      'Микропайка, замена компонентов',      'repair',      6000.00,  TRUE),
    ('Замена клавиатуры ноутбука',    'Включая переборку верхней части',     'repair',      3200.00,  TRUE),
    ('Настройка и перенос данных',    'Перенос с устройства на новое',      'software',     800.00,  TRUE),
    ('Профилактика планшета',         'Чистка, проверка разъёмов, обновление','maintenance',  900.00,  TRUE);

INSERT INTO clients (full_name, phone, email, birth_date) VALUES
    ('Иванов Иван Иванович',       '+79000000001', 'ivanov.i@example.com',   DATE '1990-05-12'),
    ('Петрова Мария Сергеевна',    '+79000000002', 'petrova.m@example.com',  DATE '1985-11-23'),
    ('Сидоров Алексей Дмитриевич', '+79000000003', NULL,                     DATE '1995-02-14'),
    ('Козлова Анна Викторовна',    '+79000000004', 'kozlova.a@example.com',  DATE '1988-07-30'),
    ('Новиков Сергей Павлович',    '+79000000005', 'novikov.s@example.com',  DATE '1992-09-05'),
    ('Фёдорова Ольга Игоревна',    '+79000000006', NULL,                     DATE '1991-04-18'),
    ('Смирнов Дмитрий Олегович',   '+79000000007', 'smirnov.d@example.com',  DATE '1987-12-01'),
    ('Орлова Наталья Андреевна',   '+79000000008', 'orlova.n@example.com',   DATE '1993-06-25'),
    ('Васильев Игорь Сергеевич',   '+79000000009', NULL,                     DATE '1989-10-10'),
    ('Захарова Елена Николаевна',  '+79000000010', 'zakharova.e@example.com',DATE '1994-03-17'),
    ('Павлов Артём Владимирович',  '+79000000011', NULL,                     DATE '1996-08-08'),
    ('Киселёва Юлия Павловна',     '+79000000012', 'kiseleva.y@example.com', DATE '1990-01-29'),
    ('Громов Максим Андреевич',    '+79000000013', NULL,                     DATE '1986-05-21'),
    ('Титова Светлана Дмитриевна', '+79000000014', 'titova.s@example.com',   DATE '1992-09-14'),
    ('Белов Никита Игоревич',      '+79000000015', NULL,                     DATE '1997-12-03'),
    ('Егорова Алина Сергеевна',    '+79000000016', 'egorova.a@example.com',  DATE '1991-07-19'),
    ('Куликов Павел Игоревич',      '+79000000017', NULL,                     DATE '1988-04-02'),
    ('Медведева Дарья Олеговна',   '+79000000018', 'medvedeva.d@example.com',DATE '1993-10-27'),
    ('Тарасов Владимир Николаевич','+79000000019', NULL,                     DATE '1985-02-11'),
    ('Степанова Полина Артёмовна', '+79000000020', 'stepanova.p@example.com',DATE '1995-06-16');

INSERT INTO devices (client_id, device_type, brand, model, serial_number, received_at)
SELECT
    1 + ((g - 1) % 19),
    (ARRAY['smartphone','laptop','tablet','desktop','tv','other'])[1 + (g % 6)],
    (ARRAY['Apple','Samsung','Xiaomi','Lenovo','HP','Apple','Samsung','Huawei','Dell','ASUS'])[1 + (g % 10)],
    (ARRAY['iPhone 13','Galaxy S23','Redmi Note 12','ThinkPad T14','Pavilion 15','MacBook Air','Galaxy Tab S9','MatePad 11','Inspiron 15','Zenbook 14'])[1 + (g % 10)],
    'SN-' || lpad(g::text, 6, '0'),
    now() - (g || ' days')::interval
FROM generate_series(1, 30) AS g;

INSERT INTO orders (device_id, employee_id, status, accepted_on,
                    planned_completion_on, completed_on, notes)
SELECT
    1 + ((g - 1) % 28),
    1 + ((g - 1) % 4),
    CASE
        WHEN g % 10 = 0 THEN 'cancelled'      -- 10,20,30,40,50 -> 5 отменённых
        WHEN g % 4  = 0 THEN 'completed'      -- завершённые (без пересечений с cancelled)
        WHEN g % 9  = 0 THEN 'in_progress'    -- выполняемые
        ELSE 'accepted'                       -- принятые
    END,
    CURRENT_DATE - (10 + ((g * 7) % 170)),
    CURRENT_DATE - (10 + ((g * 7) % 170))
        + CASE WHEN g % 6 = 0 THEN 2 ELSE 5 + (g % 20) END,
    CASE
        WHEN g % 10 = 0 OR g % 4 <> 0 THEN NULL
        ELSE CURRENT_DATE - (10 + ((g * 7) % 170)) + (2 + (g % 9))
    END,
    CASE
        WHEN g % 10 = 0 THEN 'Заказ отменён клиентом'
        WHEN g % 4  = 0 THEN 'Ремонт выполнен, устройство выдано'
        WHEN g % 9  = 0 THEN 'В работе у мастера'
        ELSE 'Принят, ожидает диагностики'
    END
FROM generate_series(1, 50) AS g;

INSERT INTO order_items (order_id, service_id, quantity, unit_price)
SELECT
    o.order_id,
    1 + ((o.order_id * 3 + k) % 10),
    1 + ((o.order_id + k) % 3),
    s.price
FROM orders o
CROSS JOIN generate_series(1, 2) AS k
JOIN services s
    ON s.service_id = 1 + ((o.order_id * 3 + k) % 10)
ORDER BY o.order_id, k;

COMMIT;
