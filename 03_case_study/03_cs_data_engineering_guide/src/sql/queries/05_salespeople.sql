-- 5. Orders and sales by salesperson
-- Orders and sales are totalled separately first. Joining the two fact tables directly
-- would repeat rows and inflate the totals.
WITH orders AS (
    SELECT
        salesperson_key
        ,COUNT(DISTINCT order_id)   AS orders
        ,SUM(amount_excluding_tax)  AS order_value
    FROM fact_order
    GROUP BY salesperson_key
)
,sales AS (
    SELECT
        salesperson_key
        ,SUM(amount_excluding_tax)  AS sales
        ,SUM(profit)                AS profit
    FROM fact_sale
    GROUP BY salesperson_key
)
SELECT
    e.full_name
    ,o.orders
    ,o.order_value
    ,ROUND(o.order_value / o.orders, 2) AS average_order_value
    ,s.sales
    ,s.profit
FROM orders AS o
INNER JOIN sales AS s
    ON o.salesperson_key = s.salesperson_key
INNER JOIN dim_employee AS e
    ON o.salesperson_key = e.employee_key
ORDER BY s.sales DESC;
