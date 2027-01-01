-- 3a. Top 10 customers by sales
-- Grouped by customer_id, so all versions of a customer count as one.
SELECT
    c.customer_id
    ,c.customer_name
    ,COUNT(DISTINCT f.invoice_id) AS invoices
    ,SUM(f.amount_excluding_tax)  AS sales
    ,ROUND(100 * SUM(f.amount_excluding_tax) / SUM(SUM(f.amount_excluding_tax)) OVER (), 2) AS share_of_sales_pct
FROM fact_sale AS f
INNER JOIN dim_customer AS c
    ON f.customer_key = c.customer_key
GROUP BY c.customer_id, c.customer_name
ORDER BY sales DESC
LIMIT 10;
