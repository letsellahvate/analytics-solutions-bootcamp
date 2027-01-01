-- 4c. Top 10 cities by sales
-- Grouped by city_key, because different states have cities with the same name.
SELECT
    t.city_name
    ,t.state_province
    ,t.sales_territory
    ,COUNT(DISTINCT c.customer_id) AS customers
    ,SUM(f.amount_excluding_tax)   AS sales
    ,SUM(f.profit)                 AS profit
FROM fact_sale AS f
INNER JOIN dim_city AS t
    ON f.city_key = t.city_key
INNER JOIN dim_customer AS c
    ON f.customer_key = c.customer_key
GROUP BY t.city_key, t.city_name, t.state_province, t.sales_territory
ORDER BY sales DESC
LIMIT 10;
