-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 7. Final checks
-- MAGIC These test the pipeline itself. Every number must be 0, or the run stops with an error.

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.pipeline_checks AS
SELECT 'every raw order was checked' AS check_name, abs((SELECT count(*) FROM workspace.olist_raw.orders) - (SELECT count(*) FROM workspace.olist_processed.checked_orders)) AS problems
UNION ALL SELECT 'every raw item was checked', abs((SELECT count(*) FROM workspace.olist_raw.order_items) - (SELECT count(*) FROM workspace.olist_processed.checked_order_items))
UNION ALL SELECT 'every raw payment was checked', abs((SELECT count(*) FROM workspace.olist_raw.payments) - (SELECT count(*) FROM workspace.olist_processed.checked_payments))
UNION ALL SELECT 'every raw review was checked', abs((SELECT count(*) FROM workspace.olist_raw.reviews) - (SELECT count(*) FROM workspace.olist_processed.checked_reviews))
UNION ALL SELECT 'every raw customer was checked', abs((SELECT count(*) FROM workspace.olist_raw.customers) - (SELECT count(*) FROM workspace.olist_processed.checked_customers))
UNION ALL SELECT 'every raw product was checked', abs((SELECT count(*) FROM workspace.olist_raw.products) - (SELECT count(*) FROM workspace.olist_processed.checked_products))
UNION ALL SELECT 'every raw seller was checked', abs((SELECT count(*) FROM workspace.olist_raw.sellers) - (SELECT count(*) FROM workspace.olist_processed.checked_sellers))
UNION ALL SELECT 'valid + quarantined = all records', (SELECT abs(sum(records) - sum(valid_records) - (SELECT count(*) FROM workspace.olist_processed.quarantine)) FROM workspace.olist_processed.dq_table_results)
UNION ALL SELECT 'every failed rule is documented', (SELECT count(*) FROM (SELECT explode(failed_rules) AS rule_id FROM workspace.olist_processed.quarantine) f LEFT ANTI JOIN workspace.olist_processed.dq_rules r ON f.rule_id = r.rule_id)
UNION ALL SELECT 'no quarantined order in fact_order', (SELECT count(*) FROM workspace.olist_mart.fact_order f JOIN workspace.olist_processed.quarantine q ON q.table_name = 'orders' AND q.record_key = f.order_id)
UNION ALL SELECT 'no item from a quarantined order', (SELECT count(*) FROM workspace.olist_mart.fact_order_item f JOIN workspace.olist_processed.quarantine q ON q.table_name = 'orders' AND q.record_key = f.order_id)
UNION ALL SELECT 'fact_order has every valid order', abs((SELECT count(*) FROM workspace.olist_processed.valid_orders) - (SELECT count(*) FROM workspace.olist_mart.fact_order))
UNION ALL SELECT 'fact_order has one row per order', (SELECT count(*) - count(DISTINCT order_id) FROM workspace.olist_mart.fact_order)
UNION ALL SELECT 'fact_order_item has one row per item', (SELECT count(*) - count(DISTINCT order_id, order_item_id) FROM workspace.olist_mart.fact_order_item)
UNION ALL SELECT 'sales match the valid items', (SELECT CAST(abs(sum(sales) - (SELECT sum(price_amount) FROM workspace.olist_processed.valid_order_items)) * 100 AS BIGINT) FROM workspace.olist_mart.fact_order)
UNION ALL SELECT 'both reports show the same sales', CAST(abs((SELECT sum(`Sales`) FROM workspace.olist_mart.orders_report) - (SELECT sum(`Sales`) FROM workspace.olist_mart.order_items_report)) * 100 AS BIGINT);

-- COMMAND ----------

SELECT * FROM workspace.olist_processed.pipeline_checks ORDER BY problems DESC, check_name;

-- COMMAND ----------

SELECT IF(sum(problems) = 0, 'All checks passed', raise_error('A final check failed. See pipeline_checks.')) AS result
FROM workspace.olist_processed.pipeline_checks;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## How much did quarantine change the numbers?
-- MAGIC The same numbers before and after removing the quarantined records, for January 2017 to August 2018.

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.dq_impact AS
WITH raw_items AS (
  SELECT order_id, sum(CAST(price AS DECIMAL(10, 2))) AS sales FROM workspace.olist_raw.order_items GROUP BY order_id
),
raw_reviews AS (
  SELECT order_id, CAST(review_score AS INT) AS score FROM workspace.olist_raw.reviews
  QUALIFY row_number() OVER (PARTITION BY order_id ORDER BY review_answer_timestamp DESC, review_id) = 1
),
before AS (
  SELECT count(i.order_id) AS orders, sum(i.sales) AS sales,
    (SELECT avg(r.score) FROM raw_reviews r JOIN workspace.olist_raw.orders x ON r.order_id = x.order_id
     WHERE left(x.order_purchase_timestamp, 7) BETWEEN '2017-01' AND '2018-08') AS review
  FROM workspace.olist_raw.orders o JOIN raw_items i ON o.order_id = i.order_id
  WHERE o.order_status NOT IN ('canceled', 'unavailable') AND left(o.order_purchase_timestamp, 7) BETWEEN '2017-01' AND '2018-08'
),
late_before AS (
  SELECT avg(IF(CAST(order_delivered_customer_date AS DATE) > CAST(order_estimated_delivery_date AS DATE), 1, 0)) AS late
  FROM workspace.olist_raw.orders
  WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL AND left(order_purchase_timestamp, 7) BETWEEN '2017-01' AND '2018-08'
),
after AS (
  SELECT count(DISTINCT `Sale order ID`) AS orders, sum(`Sales`) AS sales, avg(`Late`) AS late, avg(`Review score`) AS review
  FROM workspace.olist_mart.orders_report
)
SELECT 1 AS position, 'Orders' AS metric, CAST(b.orders AS DOUBLE) AS before_checks, CAST(a.orders AS DOUBLE) AS after_checks FROM before b, after a
UNION ALL SELECT 2, 'Sales (R$)', CAST(b.sales AS DOUBLE), CAST(a.sales AS DOUBLE) FROM before b, after a
UNION ALL SELECT 3, 'Late deliveries (%)', round(100 * l.late, 2), round(100 * a.late, 2) FROM late_before l, after a
UNION ALL SELECT 4, 'Average review', round(b.review, 3), round(a.review, 3) FROM before b, after a;

-- COMMAND ----------

SELECT metric, before_checks, after_checks, round(100 * (after_checks - before_checks) / before_checks, 2) AS change_percent
FROM workspace.olist_processed.dq_impact ORDER BY position;
