-- 8c. The 10 orders with the most valuable missing items
SELECT
    original.order_id
    ,original.order_date
    ,c.customer_name
    ,backorder.order_id                                 AS backorder_order_id
    ,backorder.missing_value
    ,s.days_order_to_invoice                            AS backorder_days_to_invoice
FROM (
    SELECT DISTINCT f.order_id, f.backorder_order_id, f.customer_key, d.full_date AS order_date
    FROM fact_order AS f
    INNER JOIN dim_date AS d
        ON f.order_date_key = d.date_key
    WHERE f.backorder_order_id IS NOT NULL
) AS original
INNER JOIN (
    SELECT order_id, SUM(amount_excluding_tax) AS missing_value
    FROM fact_order
    WHERE is_backorder
    GROUP BY order_id
) AS backorder
    ON original.backorder_order_id = backorder.order_id
INNER JOIN dim_customer AS c
    ON original.customer_key = c.customer_key
LEFT JOIN (SELECT DISTINCT order_id, days_order_to_invoice FROM fact_sale) AS s
    ON backorder.order_id = s.order_id
ORDER BY backorder.missing_value DESC, original.order_id
LIMIT 10;
