-- 10. Customer attributes at the time of each sale, before and after a change
-- Shows the last two invoices before each change, and the first one after it.
WITH invoices AS (
    SELECT
        f.invoice_id
        ,d.full_date                 AS invoice_date
        ,c.customer_key
        ,c.customer_id
        ,c.customer_name
        ,c.customer_category
        ,c.buying_group
        ,c.credit_limit
        ,c.is_current
        ,SUM(f.amount_excluding_tax) AS sales
    FROM fact_sale AS f
    INNER JOIN dim_customer AS c
        ON f.customer_key = c.customer_key
    INNER JOIN dim_date AS d
        ON f.invoice_date_key = d.date_key
    WHERE c.customer_id IN (SELECT customer_id FROM dim_customer WHERE NOT is_current)
    GROUP BY ALL
)
,ranked AS (
    SELECT
        *
        ,ROW_NUMBER() OVER (PARTITION BY customer_key ORDER BY invoice_date DESC, invoice_id DESC) AS latest
        ,ROW_NUMBER() OVER (PARTITION BY customer_key ORDER BY invoice_date, invoice_id)           AS earliest
    FROM invoices
)
SELECT
    customer_name
    ,invoice_id
    ,invoice_date
    ,sales
    ,customer_key
    ,customer_category AS category_at_sale
    ,buying_group      AS buying_group_at_sale
    ,credit_limit      AS credit_limit_at_sale
    ,CASE WHEN is_current THEN 'After' ELSE 'Before' END AS change
FROM ranked
WHERE (NOT is_current AND latest <= 2)
    OR (is_current AND earliest = 1)
ORDER BY customer_id, invoice_date, invoice_id;
