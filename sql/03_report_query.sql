-- =====================================================
--  Просроченные платежи
-- =====================================================

-- Задача: 
-- 1. Количество клиентов с просроченной оплатой за текущий месяц
-- 2. Общая сумма неоплаченных счетов
-- 3. Сравнение с предыдущим месяцем

-- =====================================================
-- Основной запрос с использованием CTE
-- =====================================================

WITH current_month_stats AS (
    -- Статистика за текущий месяц
    SELECT 
        COUNT(DISTINCT r.client_id) as clients_overdue_count,
        COALESCE(SUM(i.amount), 0) as total_overdue_amount,
        ARRAY_AGG(DISTINCT c.name) as client_names
    FROM invoices i
    JOIN requests r ON i.request_id = r.request_id
    JOIN clients c ON r.client_id = c.client_id
    WHERE i.payment_date IS NULL           -- Не оплачено
        AND i.due_date < CURRENT_DATE      -- Просрочено
        AND EXTRACT(MONTH FROM i.due_date) = EXTRACT(MONTH FROM CURRENT_DATE)
        AND EXTRACT(YEAR FROM i.due_date) = EXTRACT(YEAR FROM CURRENT_DATE)
),
previous_month_stats AS (
    -- Статистика за предыдущий месяц
    SELECT 
        COUNT(DISTINCT r.client_id) as clients_overdue_count,
        COALESCE(SUM(i.amount), 0) as total_overdue_amount,
        ARRAY_AGG(DISTINCT c.name) as client_names
    FROM invoices i
    JOIN requests r ON i.request_id = r.request_id
    JOIN clients c ON r.client_id = c.client_id
    WHERE i.payment_date IS NULL 
        AND i.due_date < CURRENT_DATE
        AND (
            -- Стандартный случай (не январь)
            (EXTRACT(MONTH FROM CURRENT_DATE) > 1 
             AND EXTRACT(MONTH FROM i.due_date) = EXTRACT(MONTH FROM CURRENT_DATE) - 1
             AND EXTRACT(YEAR FROM i.due_date) = EXTRACT(YEAR FROM CURRENT_DATE))
            OR
            -- Переход через год (январь → декабрь)
            (EXTRACT(MONTH FROM CURRENT_DATE) = 1 
             AND EXTRACT(MONTH FROM i.due_date) = 12 
             AND EXTRACT(YEAR FROM i.due_date) = EXTRACT(YEAR FROM CURRENT_DATE) - 1)
        )
),
detailed_current AS (
    -- Детализация по клиентам за текущий месяц
    SELECT 
        c.client_id,
        c.name as client_name,
        COUNT(i.invoice_id) as overdue_invoices_count,
        SUM(i.amount) as total_overdue_sum,
        MIN(i.due_date) as earliest_due_date,
        MAX(i.due_date) as latest_due_date
    FROM clients c
    JOIN requests r ON c.client_id = r.client_id
    JOIN invoices i ON r.request_id = i.request_id
    WHERE i.payment_date IS NULL 
        AND i.due_date < CURRENT_DATE
        AND EXTRACT(MONTH FROM i.due_date) = EXTRACT(MONTH FROM CURRENT_DATE)
        AND EXTRACT(YEAR FROM i.due_date) = EXTRACT(YEAR FROM CURRENT_DATE)
    GROUP BY c.client_id, c.name
)
-- =====================================================
-- Итоговый отчет
-- =====================================================
SELECT 
    TO_CHAR(CURRENT_DATE, 'TMMonth YYYY') as reporting_period,
    
    -- Текущий месяц
    cms.clients_overdue_count as clients_with_overdue_current,
    cms.total_overdue_amount as total_overdue_sum_rub_current,
    cms.client_names as overdue_clients_list_current,
    
    -- Предыдущий месяц
    pms.clients_overdue_count as clients_with_overdue_prev,
    pms.total_overdue_amount as total_overdue_sum_rub_prev,
    pms.client_names as overdue_clients_list_prev,
    
    -- Изменения (абсолютные)
    (cms.clients_overdue_count - pms.clients_overdue_count) as clients_change_absolute,
    (cms.total_overdue_amount - pms.total_overdue_amount) as amount_change_absolute_rub,
    
    -- Изменения (процентные)
    CASE 
        WHEN pms.clients_overdue_count = 0 THEN 
            CASE WHEN cms.clients_overdue_count > 0 THEN 100.00 ELSE 0.00 END
        ELSE 
            ROUND(((cms.clients_overdue_count - pms.clients_overdue_count)::NUMERIC / 
                   pms.clients_overdue_count * 100), 2)
    END as clients_change_percent,
    
    CASE 
        WHEN pms.total_overdue_amount = 0 THEN 
            CASE WHEN cms.total_overdue_amount > 0 THEN 100.00 ELSE 0.00 END
        ELSE 
            ROUND(((cms.total_overdue_amount - pms.total_overdue_amount)::NUMERIC / 
                   pms.total_overdue_amount * 100), 2)
    END as amount_change_percent,
    
    -- Динамика
    CASE 
        WHEN cms.total_overdue_amount > pms.total_overdue_amount THEN '↗ Ухудшение'
        WHEN cms.total_overdue_amount < pms.total_overdue_amount THEN '↘ Улучшение'
        ELSE '→ Без изменений'
    END as trend

FROM current_month_stats cms
CROSS JOIN previous_month_stats pms;

-- =====================================================
-- Детализация по клиентам (дополнительный отчет)
-- =====================================================

SELECT 
    '=== ДЕТАЛИЗАЦИЯ ПО КЛИЕНТАМ (Текущий месяц) ===' as section;

SELECT 
    dc.client_name,
    dc.overdue_invoices_count as overdue_invoices,
    dc.total_overdue_sum as total_overdue_rub,
    dc.earliest_due_date,
    dc.latest_due_date,
    CURRENT_DATE - dc.earliest_due_date as max_days_overdue
FROM detailed_current dc
ORDER BY dc.total_overdue_sum DESC;



SELECT 
    '=== БЫСТРЫЙ ОТЧЕТ ===' as section;

SELECT 
    EXTRACT(MONTH FROM CURRENT_DATE) || '/' || EXTRACT(YEAR FROM CURRENT_DATE) as period,
    COUNT(DISTINCT r.client_id) as overdue_clients,
    SUM(i.amount) as total_overdue_rub,
    COUNT(i.invoice_id) as total_invoices_count
FROM invoices i
JOIN requests r ON i.request_id = r.request_id
WHERE i.payment_date IS NULL 
    AND i.due_date < CURRENT_DATE
    AND EXTRACT(MONTH FROM i.due_date) = EXTRACT(MONTH FROM CURRENT_DATE)
    AND EXTRACT(YEAR FROM i.due_date) = EXTRACT(YEAR FROM CURRENT_DATE)
GROUP BY EXTRACT(MONTH FROM CURRENT_DATE), EXTRACT(YEAR FROM CURRENT_DATE);

SELECT 'Report generated successfully!' as status;