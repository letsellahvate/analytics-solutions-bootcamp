-- 2a. Top 10 products by sales, with their rank by profit
SELECT
    i.stock_item_name
    ,SUM(f.quantity)             AS quantity
    ,SUM(f.amount_excluding_tax) AS sales
    ,SUM(f.profit)               AS profit
    ,RANK() OVER (ORDER BY SUM(f.amount_excluding_tax) DESC) AS sales_rank
    ,RANK() OVER (ORDER BY SUM(f.profit) DESC)               AS profit_rank
FROM fact_sale AS f
INNER JOIN dim_stock_item AS i
    ON f.stock_item_key = i.stock_item_key
GROUP BY i.stock_item_key, i.stock_item_name
ORDER BY sales DESC
LIMIT 10;
