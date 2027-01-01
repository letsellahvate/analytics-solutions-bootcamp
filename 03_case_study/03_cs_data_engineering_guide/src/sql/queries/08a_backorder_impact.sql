-- 8a. Business impact of backorders
-- When items are missing, they move to a new order, the backorder.
WITH orders AS (
    SELECT
        order_id
        ,ANY_VALUE(backorder_order_id)  AS backorder_order_id
        ,ANY_VALUE(is_backorder)        AS is_backorder
        ,SUM(quantity)                  AS quantity
        ,SUM(amount_excluding_tax)      AS order_value
    FROM fact_order
    GROUP BY order_id
)
,invoices AS (
    SELECT order_id, SUM(amount_excluding_tax) AS invoiced_value
    FROM fact_sale
    GROUP BY order_id
)
SELECT
    COUNT(*)                                               AS all_orders
    ,COUNT(o.backorder_order_id)                           AS orders_with_missing_items
    ,ROUND(100 * COUNT(o.backorder_order_id) / COUNT(*), 1) AS missing_items_pct
    ,SUM(o.quantity) FILTER (WHERE o.is_backorder)         AS backordered_quantity
    ,SUM(o.order_value) FILTER (WHERE o.is_backorder)      AS backordered_value
    ,ROUND(100 * SUM(o.order_value) FILTER (WHERE o.is_backorder) / SUM(o.order_value), 1) AS share_of_order_value_pct
    ,COUNT(*) FILTER (WHERE o.is_backorder AND i.order_id IS NULL)           AS backorders_not_invoiced
    ,SUM(o.order_value) FILTER (WHERE o.is_backorder AND i.order_id IS NULL) AS value_not_invoiced
FROM orders AS o
LEFT JOIN invoices AS i
    ON o.order_id = i.order_id;
