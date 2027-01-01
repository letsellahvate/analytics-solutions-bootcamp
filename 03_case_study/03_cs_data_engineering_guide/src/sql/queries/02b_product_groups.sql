-- 2b. Sales and profit by product group
-- A product can be in several groups, so do not add these rows together.
SELECT
    b.stock_group_name
    ,COUNT(DISTINCT f.stock_item_key) AS products_sold
    ,SUM(f.amount_excluding_tax)      AS sales
    ,SUM(f.profit)                    AS profit
    ,ROUND(100 * SUM(f.profit) / SUM(f.amount_excluding_tax), 1) AS profit_margin_pct
FROM fact_sale AS f
INNER JOIN bridge_stock_item_group AS b
    ON f.stock_item_key = b.stock_item_key
GROUP BY b.stock_group_name
ORDER BY sales DESC;
