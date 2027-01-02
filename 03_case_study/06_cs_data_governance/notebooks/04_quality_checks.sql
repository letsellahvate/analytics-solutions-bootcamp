-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 4. Quality checks, valid records and quarantine
-- MAGIC Every record gets a list of the rules it failed.
-- MAGIC
-- MAGIC - `failed_rules` is empty: the record is **valid**.
-- MAGIC - `failed_rules` has at least one rule: the record goes to **quarantine**.
-- MAGIC - `warnings` never blocks a record.
-- MAGIC
-- MAGIC A missing date is fine if that step has not happened yet, like an order that is still on its way. Customers, products and sellers are checked first, then orders, then everything that belongs to an order.

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.checked_customers AS
WITH counted AS (
  SELECT *, count(*) OVER (PARTITION BY customer_id) AS copies FROM workspace.olist_raw.customers
)
SELECT * EXCEPT (copies),
  array_compact(array(
    IF(customer_id IS NOT NULL AND customer_unique_id IS NOT NULL, NULL, 'CUS-01'),
    IF(copies = 1, NULL, 'CUS-02'),
    IF(coalesce(customer_state IN ('AC','AL','AM','AP','BA','CE','DF','ES','GO','MA','MG','MS','MT','PA','PB','PE','PI','PR','RJ','RN','RO','RR','RS','SC','SE','SP','TO'), false), NULL, 'CUS-03')
  )) AS failed_rules,
  CAST(array() AS ARRAY<STRING>) AS warnings
FROM counted;

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.checked_products AS
WITH counted AS (
  SELECT p.*, t.product_category_name_english, count(*) OVER (PARTITION BY p.product_id) AS copies
  FROM workspace.olist_raw.products p
  LEFT JOIN workspace.olist_raw.category_translation t ON p.product_category_name = t.product_category_name
)
SELECT * EXCEPT (copies),
  array_compact(array(
    IF(product_id IS NOT NULL, NULL, 'PRD-01'),
    IF(copies = 1, NULL, 'PRD-02')
  )) AS failed_rules,
  array_compact(array(
    IF(product_category_name IS NOT NULL, NULL, 'PRD-03'),
    IF(product_category_name IS NULL OR product_category_name_english IS NOT NULL, NULL, 'PRD-04')
  )) AS warnings
FROM counted;

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.checked_sellers AS
WITH counted AS (
  SELECT *, count(*) OVER (PARTITION BY seller_id) AS copies FROM workspace.olist_raw.sellers
)
SELECT * EXCEPT (copies),
  array_compact(array(
    IF(seller_id IS NOT NULL, NULL, 'SEL-01'),
    IF(copies = 1, NULL, 'SEL-02'),
    IF(coalesce(seller_state IN ('AC','AL','AM','AP','BA','CE','DF','ES','GO','MA','MG','MS','MT','PA','PB','PE','PI','PR','RJ','RN','RO','RR','RS','SC','SE','SP','TO'), false), NULL, 'SEL-03')
  )) AS failed_rules,
  array_compact(array(
    IF(coalesce(NOT seller_city RLIKE '[0-9@/,(\\\\]', false), NULL, 'SEL-04')
  )) AS warnings
FROM counted;

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.checked_orders AS
WITH items AS (
  SELECT order_id, sum(try_cast(price AS DECIMAL(10, 2)) + try_cast(freight_value AS DECIMAL(10, 2))) AS item_total
  FROM workspace.olist_raw.order_items GROUP BY order_id
),
paid AS (
  SELECT order_id, sum(try_cast(payment_value AS DECIMAL(10, 2))) AS paid_total
  FROM workspace.olist_raw.payments GROUP BY order_id
),
valid_customers AS (
  SELECT DISTINCT customer_id FROM workspace.olist_processed.checked_customers WHERE size(failed_rules) = 0
),
typed AS (
  SELECT o.*, i.item_total, p.paid_total,
    c.customer_id IS NOT NULL AS customer_ok,
    try_cast(o.order_purchase_timestamp AS TIMESTAMP) AS purchased_at,
    try_cast(o.order_approved_at AS TIMESTAMP) AS approved_at,
    try_cast(o.order_delivered_carrier_date AS TIMESTAMP) AS shipped_at,
    try_cast(o.order_delivered_customer_date AS TIMESTAMP) AS delivered_at,
    try_cast(o.order_estimated_delivery_date AS DATE) AS estimated_date,
    count(*) OVER (PARTITION BY o.order_id) AS copies
  FROM workspace.olist_raw.orders o
  LEFT JOIN items i ON o.order_id = i.order_id
  LEFT JOIN paid p ON o.order_id = p.order_id
  LEFT JOIN valid_customers c ON o.customer_id = c.customer_id
)
SELECT * EXCEPT (copies, customer_ok),
  array_compact(array(
    IF(order_id IS NOT NULL AND customer_id IS NOT NULL AND order_purchase_timestamp IS NOT NULL, NULL, 'ORD-01'),
    IF(copies = 1, NULL, 'ORD-02'),
    IF(coalesce(order_status IN ('created','approved','invoiced','processing','shipped','delivered','canceled','unavailable'), false), NULL, 'ORD-03'),
    IF((order_purchase_timestamp IS NULL OR purchased_at IS NOT NULL)
       AND (order_approved_at IS NULL OR approved_at IS NOT NULL)
       AND (order_delivered_carrier_date IS NULL OR shipped_at IS NOT NULL)
       AND (order_delivered_customer_date IS NULL OR delivered_at IS NOT NULL)
       AND (order_estimated_delivery_date IS NULL OR estimated_date IS NOT NULL), NULL, 'ORD-04'),
    IF(order_status = 'delivered' AND order_delivered_customer_date IS NULL, 'ORD-05', NULL),
    IF(shipped_at < purchased_at, 'ORD-06', NULL),
    IF(delivered_at < purchased_at OR delivered_at < shipped_at, 'ORD-07', NULL),
    IF(customer_ok, NULL, 'ORD-08'),
    IF(order_status IN ('invoiced', 'shipped', 'delivered') AND item_total IS NULL, 'ORD-09', NULL)
  )) AS failed_rules,
  array_compact(array(
    IF(shipped_at < approved_at, 'ORD-10', NULL),
    IF(order_status <> 'delivered' AND delivered_at IS NOT NULL, 'ORD-11', NULL),
    IF(timestampdiff(DAY, purchased_at, delivered_at) >= 120, 'ORD-12', NULL),
    IF(item_total IS NOT NULL AND abs(item_total - coalesce(paid_total, 0)) > 1, 'ORD-13', NULL)
  )) AS warnings
FROM typed;

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.checked_order_items AS
WITH typed AS (
  SELECT i.*,
    try_cast(i.price AS DECIMAL(10, 2)) AS price_amount,
    try_cast(i.freight_value AS DECIMAL(10, 2)) AS freight_amount,
    try_cast(i.shipping_limit_date AS TIMESTAMP) AS shipping_limit_at,
    o.purchased_at, o.order_id IS NOT NULL AS order_ok,
    p.product_id IS NOT NULL AND s.seller_id IS NOT NULL AS links_ok,
    count(*) OVER (PARTITION BY i.order_id, i.order_item_id) AS copies
  FROM workspace.olist_raw.order_items i
  LEFT JOIN (SELECT DISTINCT order_id, purchased_at FROM workspace.olist_processed.checked_orders WHERE size(failed_rules) = 0) o ON i.order_id = o.order_id
  LEFT JOIN (SELECT DISTINCT product_id FROM workspace.olist_processed.checked_products WHERE size(failed_rules) = 0) p ON i.product_id = p.product_id
  LEFT JOIN (SELECT DISTINCT seller_id FROM workspace.olist_processed.checked_sellers WHERE size(failed_rules) = 0) s ON i.seller_id = s.seller_id
)
SELECT * EXCEPT (copies, order_ok, links_ok, purchased_at),
  array_compact(array(
    IF(order_id IS NOT NULL AND order_item_id IS NOT NULL AND product_id IS NOT NULL AND seller_id IS NOT NULL, NULL, 'ITM-01'),
    IF(copies = 1, NULL, 'ITM-02'),
    IF(coalesce(price_amount > 0 AND freight_amount >= 0, false), NULL, 'ITM-03'),
    IF(links_ok, NULL, 'ITM-04'),
    IF(order_ok, NULL, 'ITM-05')
  )) AS failed_rules,
  array_compact(array(
    IF(shipping_limit_at > purchased_at + INTERVAL 90 DAYS, 'ITM-06', NULL)
  )) AS warnings
FROM typed;

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.checked_payments AS
WITH typed AS (
  SELECT p.*,
    try_cast(p.payment_value AS DECIMAL(10, 2)) AS payment_amount,
    try_cast(p.payment_installments AS INT) AS installments,
    o.order_id IS NOT NULL AS order_ok,
    count(*) OVER (PARTITION BY p.order_id, p.payment_sequential) AS copies
  FROM workspace.olist_raw.payments p
  LEFT JOIN (SELECT DISTINCT order_id FROM workspace.olist_processed.checked_orders WHERE size(failed_rules) = 0) o ON p.order_id = o.order_id
)
SELECT * EXCEPT (copies, order_ok),
  array_compact(array(
    IF(order_id IS NOT NULL AND payment_sequential IS NOT NULL AND copies = 1, NULL, 'PAY-01'),
    IF(coalesce(payment_type IN ('credit_card', 'boleto', 'voucher', 'debit_card'), false), NULL, 'PAY-02'),
    IF(coalesce(payment_amount > 0, false), NULL, 'PAY-03'),
    IF(order_ok, NULL, 'PAY-04')
  )) AS failed_rules,
  CAST(array() AS ARRAY<STRING>) AS warnings
FROM typed;

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.checked_reviews AS
WITH typed AS (
  SELECT r.*,
    try_cast(r.review_score AS INT) AS score,
    try_cast(r.review_creation_date AS DATE) AS created_date,
    try_cast(r.review_answer_timestamp AS TIMESTAMP) AS answered_at,
    raw_order.purchased_at,
    coalesce(size(raw_order.failed_rules) = 0, false) AS order_ok,
    count(*) OVER (PARTITION BY r.review_id) AS copies
  FROM workspace.olist_raw.reviews r
  LEFT JOIN workspace.olist_processed.checked_orders raw_order ON r.order_id = raw_order.order_id
)
SELECT * EXCEPT (copies, order_ok, purchased_at),
  array_compact(array(
    IF(coalesce(score BETWEEN 1 AND 5, false), NULL, 'REV-01'),
    IF(review_id IS NOT NULL AND copies = 1, NULL, 'REV-02'),
    IF(created_date < CAST(purchased_at AS DATE), 'REV-03', NULL),
    IF(order_ok, NULL, 'REV-04')
  )) AS failed_rules,
  CAST(array() AS ARRAY<STRING>) AS warnings
FROM typed;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Valid records
-- MAGIC Everything after this point reads only these views.

-- COMMAND ----------

CREATE OR REPLACE VIEW workspace.olist_processed.valid_customers AS SELECT * EXCEPT (failed_rules, warnings) FROM workspace.olist_processed.checked_customers WHERE size(failed_rules) = 0;
CREATE OR REPLACE VIEW workspace.olist_processed.valid_products AS SELECT * EXCEPT (failed_rules, warnings) FROM workspace.olist_processed.checked_products WHERE size(failed_rules) = 0;
CREATE OR REPLACE VIEW workspace.olist_processed.valid_sellers AS SELECT * EXCEPT (failed_rules, warnings) FROM workspace.olist_processed.checked_sellers WHERE size(failed_rules) = 0;
CREATE OR REPLACE VIEW workspace.olist_processed.valid_orders AS SELECT * EXCEPT (failed_rules, warnings) FROM workspace.olist_processed.checked_orders WHERE size(failed_rules) = 0;
CREATE OR REPLACE VIEW workspace.olist_processed.valid_order_items AS SELECT * EXCEPT (failed_rules, warnings) FROM workspace.olist_processed.checked_order_items WHERE size(failed_rules) = 0;
CREATE OR REPLACE VIEW workspace.olist_processed.valid_payments AS SELECT * EXCEPT (failed_rules, warnings) FROM workspace.olist_processed.checked_payments WHERE size(failed_rules) = 0;
CREATE OR REPLACE VIEW workspace.olist_processed.valid_reviews AS SELECT * EXCEPT (failed_rules, warnings) FROM workspace.olist_processed.checked_reviews WHERE size(failed_rules) = 0;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Quarantine
-- MAGIC One table for all failed records. It keeps the whole original record, the rules it failed and how many, so nothing is lost.

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.quarantine AS
WITH failed AS (
  SELECT 'orders' AS table_name, order_id AS record_key, order_id, failed_rules, source_file, to_json(struct(* EXCEPT (failed_rules, warnings))) AS record FROM workspace.olist_processed.checked_orders WHERE size(failed_rules) > 0
  UNION ALL SELECT 'order_items', concat_ws(' / ', order_id, order_item_id), order_id, failed_rules, source_file, to_json(struct(* EXCEPT (failed_rules, warnings))) FROM workspace.olist_processed.checked_order_items WHERE size(failed_rules) > 0
  UNION ALL SELECT 'payments', concat_ws(' / ', order_id, payment_sequential), order_id, failed_rules, source_file, to_json(struct(* EXCEPT (failed_rules, warnings))) FROM workspace.olist_processed.checked_payments WHERE size(failed_rules) > 0
  UNION ALL SELECT 'reviews', concat_ws(' / ', review_id, order_id), order_id, failed_rules, source_file, to_json(struct(* EXCEPT (failed_rules, warnings))) FROM workspace.olist_processed.checked_reviews WHERE size(failed_rules) > 0
  UNION ALL SELECT 'customers', customer_id, NULL, failed_rules, source_file, to_json(struct(* EXCEPT (failed_rules, warnings))) FROM workspace.olist_processed.checked_customers WHERE size(failed_rules) > 0
  UNION ALL SELECT 'products', product_id, NULL, failed_rules, source_file, to_json(struct(* EXCEPT (failed_rules, warnings))) FROM workspace.olist_processed.checked_products WHERE size(failed_rules) > 0
  UNION ALL SELECT 'sellers', seller_id, NULL, failed_rules, source_file, to_json(struct(* EXCEPT (failed_rules, warnings))) FROM workspace.olist_processed.checked_sellers WHERE size(failed_rules) > 0
)
SELECT table_name, record_key, order_id, size(failed_rules) AS failed_rule_count, failed_rules,
  concat_ws('; ', transform(failed_rules, r -> concat(r, ': ', rule_text[r]))) AS why_it_failed,
  source_file, record, current_timestamp() AS quarantined_at
FROM failed
CROSS JOIN (SELECT map_from_entries(collect_list(struct(rule_id, concat(field, ' - ', rule)))) AS rule_text FROM workspace.olist_processed.dq_rules);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Results for the data quality dashboard

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.dq_table_results AS
WITH all_records AS (
  SELECT 'orders' AS table_name, failed_rules, warnings FROM workspace.olist_processed.checked_orders
  UNION ALL SELECT 'order_items', failed_rules, warnings FROM workspace.olist_processed.checked_order_items
  UNION ALL SELECT 'payments', failed_rules, warnings FROM workspace.olist_processed.checked_payments
  UNION ALL SELECT 'reviews', failed_rules, warnings FROM workspace.olist_processed.checked_reviews
  UNION ALL SELECT 'customers', failed_rules, warnings FROM workspace.olist_processed.checked_customers
  UNION ALL SELECT 'products', failed_rules, warnings FROM workspace.olist_processed.checked_products
  UNION ALL SELECT 'sellers', failed_rules, warnings FROM workspace.olist_processed.checked_sellers
)
SELECT table_name, count(*) AS records, count_if(size(failed_rules) = 0) AS valid_records,
  count_if(size(failed_rules) > 0) AS quarantined_records,
  count_if(size(failed_rules) = 0 AND size(warnings) > 0) AS valid_with_warning,
  current_timestamp() AS checked_at
FROM all_records GROUP BY table_name;

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.dq_rule_results AS
WITH hits AS (
  SELECT explode(concat(failed_rules, warnings)) AS rule_id FROM workspace.olist_processed.checked_orders
  UNION ALL SELECT explode(concat(failed_rules, warnings)) FROM workspace.olist_processed.checked_order_items
  UNION ALL SELECT explode(concat(failed_rules, warnings)) FROM workspace.olist_processed.checked_payments
  UNION ALL SELECT explode(concat(failed_rules, warnings)) FROM workspace.olist_processed.checked_reviews
  UNION ALL SELECT explode(concat(failed_rules, warnings)) FROM workspace.olist_processed.checked_customers
  UNION ALL SELECT explode(concat(failed_rules, warnings)) FROM workspace.olist_processed.checked_products
  UNION ALL SELECT explode(concat(failed_rules, warnings)) FROM workspace.olist_processed.checked_sellers
),
counted AS (SELECT rule_id, count(*) AS failures FROM hits GROUP BY rule_id)
SELECT r.*, t.records AS records_checked, coalesce(c.failures, 0) AS failures,
  coalesce(c.failures, 0) / t.records AS failure_rate, t.checked_at
FROM workspace.olist_processed.dq_rules r
JOIN workspace.olist_processed.dq_table_results t ON r.table_name = t.table_name
LEFT JOIN counted c ON r.rule_id = c.rule_id;

-- COMMAND ----------

SELECT table_name, records, valid_records, quarantined_records, valid_with_warning,
  round(100 * valid_records / records, 2) AS pass_rate
FROM workspace.olist_processed.dq_table_results ORDER BY quarantined_records DESC;

-- COMMAND ----------

SELECT rule_id, action, dimension, rule, failures, round(100 * failure_rate, 2) AS failure_percent
FROM workspace.olist_processed.dq_rule_results WHERE failures > 0 ORDER BY action, failures DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Example of quarantined records

-- COMMAND ----------

SELECT table_name, record_key, failed_rule_count, why_it_failed
FROM workspace.olist_processed.quarantine ORDER BY failed_rule_count DESC, record_key LIMIT 5;
