-- 4a. Sales and profit by sales territory
SELECT
    t.sales_territory
    ,COUNT(DISTINCT c.customer_id) AS customers
    ,SUM(f.amount_excluding_tax)   AS sales
    ,SUM(f.profit)                 AS profit
    ,ROUND(SUM(f.amount_excluding_tax) / COUNT(DISTINCT c.customer_id), 2) AS sales_per_customer
FROM fact_sale AS f
INNER JOIN dim_city AS t
    ON f.city_key = t.city_key
INNER JOIN dim_customer AS c
    ON f.customer_key = c.customer_key
GROUP BY t.sales_territory
ORDER BY sales DESC;
