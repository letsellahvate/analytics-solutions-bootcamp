-- 9. How tracked customer attributes changed over time
-- These changes come from the made-up second batch.
WITH versions AS (
    SELECT
        *
        ,LAG(customer_key) OVER w      AS old_customer_key
        ,LAG(customer_category) OVER w AS old_category
        ,LAG(buying_group) OVER w      AS old_buying_group
        ,LAG(credit_limit) OVER w      AS old_credit_limit
    FROM dim_customer
    WINDOW w AS (PARTITION BY customer_id ORDER BY effective_from)
)
SELECT
    customer_id
    ,customer_name
    ,effective_from      AS changed_on
    ,old_category
    ,customer_category   AS new_category
    ,old_buying_group
    ,buying_group        AS new_buying_group
    ,old_credit_limit
    ,credit_limit        AS new_credit_limit
FROM versions
WHERE old_customer_key IS NOT NULL
ORDER BY customer_id, effective_from;
