-- 7. Days from order to invoice, for orders that were invoiced
-- Each order counts once, however many lines it has.
WITH orders AS (
    SELECT DISTINCT
        o.order_id
        ,CASE
            WHEN o.is_backorder AND o.backorder_order_id IS NOT NULL THEN 'Backorder with items missing again'
            WHEN o.is_backorder THEN 'Backorder'
            WHEN o.backorder_order_id IS NOT NULL THEN 'Order with items missing'
            ELSE 'Complete order'
        END AS order_type
        ,s.days_order_to_invoice AS days
    FROM fact_order AS o
    INNER JOIN fact_sale AS s
        ON o.order_id = s.order_id
)
SELECT
    COALESCE(order_type, 'All invoiced orders')   AS order_type
    ,COUNT(*)                                     AS orders
    ,ROUND(AVG(days), 2)                          AS average_days
    ,MEDIAN(days)                                 AS median_days
    ,MAX(days)                                    AS longest_days
    ,ROUND(100 * COUNT(*) FILTER (WHERE days = 0) / COUNT(*), 1) AS same_day_pct
    ,COUNT(*) FILTER (WHERE days > 30)            AS over_30_days
FROM orders
GROUP BY ROLLUP (order_type)
ORDER BY orders DESC;
