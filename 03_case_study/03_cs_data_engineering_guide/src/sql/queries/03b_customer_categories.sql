-- 3b. Sales by customer category
-- Uses the category each customer had at the time of the sale.
SELECT
    c.customer_category
    ,COUNT(DISTINCT c.customer_id) AS customers
    ,SUM(f.amount_excluding_tax)   AS sales
    ,ROUND(100 * SUM(f.amount_excluding_tax) / SUM(SUM(f.amount_excluding_tax)) OVER (), 1) AS share_of_sales_pct
    ,ROUND(SUM(f.amount_excluding_tax) / COUNT(DISTINCT c.customer_id), 2) AS sales_per_customer
FROM fact_sale AS f
INNER JOIN dim_customer AS c
    ON f.customer_key = c.customer_key
GROUP BY c.customer_category
ORDER BY sales DESC;
