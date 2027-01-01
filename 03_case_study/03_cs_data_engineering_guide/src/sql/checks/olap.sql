-- Checks on the warehouse, run after every dimension and fact has loaded.
-- Each line counts the rows that break a rule. All of them are critical and must be 0.

-- Row counts: nothing missing, and nothing added twice by a rerun
SELECT 'critical' AS severity, 'fact_order: row count differs from source' AS check_name, ABS((SELECT COUNT(*) FROM fact_order) - (SELECT COUNT(*) FROM asb_oltp.sales.order_lines)) AS failed_rows
UNION ALL SELECT 'critical', 'fact_sale: row count differs from source', ABS((SELECT COUNT(*) FROM fact_sale) - (SELECT COUNT(*) FROM asb_oltp.sales.invoice_lines))
UNION ALL SELECT 'critical', 'fact_order: duplicate lines', COUNT(*) - COUNT(DISTINCT order_line_id) FROM fact_order
UNION ALL SELECT 'critical', 'fact_sale: duplicate lines', COUNT(*) - COUNT(DISTINCT invoice_line_id) FROM fact_sale

-- Totals match the source. Shown in cents, so that any difference is above 0.
UNION ALL SELECT 'critical', 'fact_sale: sales total differs, in cents', CAST(ABS((SELECT SUM(amount_including_tax) FROM fact_sale) - (SELECT SUM(ExtendedPrice) FROM asb_oltp.sales.invoice_lines)) * 100 AS BIGINT)
UNION ALL SELECT 'critical', 'fact_sale: profit total differs, in cents', CAST(ABS((SELECT SUM(profit) FROM fact_sale) - (SELECT SUM(LineProfit) FROM asb_oltp.sales.invoice_lines)) * 100 AS BIGINT)

-- Every fact finds its dimensions. -1 is the "Unknown" row.
-- Orders may have no picker, so picker_key is not checked.
UNION ALL SELECT 'critical', 'fact_order: unknown customer, city, salesperson or product', COUNT(*) FROM fact_order WHERE -1 IN (customer_key, city_key, salesperson_key, stock_item_key)
UNION ALL SELECT 'critical', 'fact_sale: unknown customer, city, salesperson or product', COUNT(*) FROM fact_sale WHERE -1 IN (customer_key, city_key, salesperson_key, stock_item_key)

-- Facts use the customer version that was valid on the day
UNION ALL SELECT 'critical', 'fact_order: wrong customer version', COUNT(*) FROM fact_order AS f INNER JOIN dim_customer AS c ON f.customer_key = c.customer_key INNER JOIN dim_date AS d ON f.order_date_key = d.date_key WHERE d.full_date NOT BETWEEN c.effective_from AND c.effective_to
UNION ALL SELECT 'critical', 'fact_sale: wrong customer version', COUNT(*) FROM fact_sale AS f INNER JOIN dim_customer AS c ON f.customer_key = c.customer_key INNER JOIN dim_date AS d ON f.invoice_date_key = d.date_key WHERE d.full_date NOT BETWEEN c.effective_from AND c.effective_to

-- Dimensions hold every source row
UNION ALL SELECT 'critical', 'dim_customer: customer missing', COUNT(*) FROM asb_oltp.sales.customers AS s ANTI JOIN dim_customer AS d ON s.CustomerID = d.customer_id
UNION ALL SELECT 'critical', 'dim_stock_item: product missing', COUNT(*) FROM asb_oltp.warehouse.stock_items AS s ANTI JOIN dim_stock_item AS d ON s.StockItemID = d.stock_item_id
UNION ALL SELECT 'critical', 'dim_city: city missing', COUNT(*) FROM asb_oltp.application.cities AS s ANTI JOIN dim_city AS d ON s.CityID = d.city_id

-- Customer history (SCD Type 2)
UNION ALL SELECT 'critical', 'dim_customer: not exactly one current version', COUNT(*) FROM (SELECT customer_id FROM dim_customer GROUP BY customer_id HAVING COUNT(*) FILTER (WHERE is_current) <> 1)
UNION ALL SELECT 'critical', 'dim_customer: version ends before it starts', COUNT(*) FROM dim_customer WHERE effective_to < effective_from
UNION ALL SELECT 'critical', 'dim_customer: overlapping versions', COUNT(*) FROM dim_customer AS a INNER JOIN dim_customer AS b ON a.customer_id = b.customer_id AND a.customer_key < b.customer_key WHERE a.effective_from <= b.effective_to AND b.effective_from <= a.effective_to
UNION ALL SELECT 'critical', 'dim_customer: new version with nothing changed', COUNT(*) FROM (
    SELECT
        (customer_category, buying_group, COALESCE(credit_limit, -1)) AS tracked
        ,LAG((customer_category, buying_group, COALESCE(credit_limit, -1))) OVER (PARTITION BY customer_id ORDER BY effective_from) AS previous
    FROM dim_customer
) WHERE tracked = previous;
