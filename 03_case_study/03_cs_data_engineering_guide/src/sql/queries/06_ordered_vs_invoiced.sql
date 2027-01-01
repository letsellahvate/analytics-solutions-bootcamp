-- 6. Share of ordered quantity that was later invoiced, by the year of the order
WITH ordered AS (
    SELECT order_date_key, SUM(quantity) AS quantity
    FROM fact_order
    GROUP BY order_date_key
)
,invoiced AS (
    SELECT order_date_key, SUM(quantity) AS quantity
    FROM fact_sale
    GROUP BY order_date_key
)
SELECT
    COALESCE(CAST(d.fiscal_year AS VARCHAR), 'All years') AS fiscal_year
    ,SUM(o.quantity)                                      AS quantity_ordered
    ,SUM(COALESCE(i.quantity, 0))                         AS quantity_invoiced
    ,SUM(o.quantity) - SUM(COALESCE(i.quantity, 0))       AS quantity_not_invoiced
    ,ROUND(100 * SUM(COALESCE(i.quantity, 0)) / SUM(o.quantity), 2) AS invoiced_pct
FROM ordered AS o
LEFT JOIN invoiced AS i
    ON o.order_date_key = i.order_date_key
INNER JOIN dim_date AS d
    ON o.order_date_key = d.date_key
GROUP BY ROLLUP (d.fiscal_year)
ORDER BY fiscal_year;
