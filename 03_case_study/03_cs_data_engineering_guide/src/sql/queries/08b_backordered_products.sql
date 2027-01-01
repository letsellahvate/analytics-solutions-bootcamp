-- 8b. Top 10 products by backordered value
SELECT
    i.stock_item_name
    ,COUNT(DISTINCT f.order_id)   AS backorders
    ,SUM(f.quantity)              AS backordered_quantity
    ,SUM(f.amount_excluding_tax)  AS backordered_value
FROM fact_order AS f
INNER JOIN dim_stock_item AS i
    ON f.stock_item_key = i.stock_item_key
WHERE f.is_backorder
GROUP BY i.stock_item_key, i.stock_item_name
ORDER BY backordered_value DESC
LIMIT 10;
