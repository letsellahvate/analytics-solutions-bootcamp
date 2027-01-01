-- 1a. Sales, quantity and profit by fiscal year
-- Fiscal years start on 1 November. 2013 and 2016 are part years.
SELECT
    d.fiscal_year
    ,MIN(d.full_date)            AS first_sale
    ,MAX(d.full_date)            AS last_sale
    ,SUM(f.quantity)             AS quantity
    ,SUM(f.amount_excluding_tax) AS sales
    ,SUM(f.profit)               AS profit
    ,ROUND(100 * SUM(f.profit) / SUM(f.amount_excluding_tax), 1) AS profit_margin_pct
FROM fact_sale AS f
INNER JOIN dim_date AS d
    ON f.invoice_date_key = d.date_key
GROUP BY d.fiscal_year
ORDER BY d.fiscal_year;
