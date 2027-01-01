-- 1b. Sales, quantity and profit by month
-- June 2016 holds only the three made-up invoices from the second batch.
SELECT
    d.fiscal_year
    ,d.fiscal_month
    ,d.year_month
    ,SUM(f.quantity)             AS quantity
    ,SUM(f.amount_excluding_tax) AS sales
    ,SUM(f.profit)               AS profit
FROM fact_sale AS f
INNER JOIN dim_date AS d
    ON f.invoice_date_key = d.date_key
GROUP BY d.fiscal_year, d.fiscal_month, d.year_month
ORDER BY d.year_month;
