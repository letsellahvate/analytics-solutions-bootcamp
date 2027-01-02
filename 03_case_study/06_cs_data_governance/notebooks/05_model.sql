-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 5. Facts and dimensions
-- MAGIC Built only from the `valid_` views.
-- MAGIC
-- MAGIC | Table | One row is |
-- MAGIC |---|---|
-- MAGIC | `fact_order` | one order |
-- MAGIC | `fact_order_item` | one item in an order |
-- MAGIC
-- MAGIC Sales are item prices without freight. Canceled and unavailable orders are not sales.

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_mart.dim_product AS
SELECT product_id,
  -- Two categories have no translation, and some translations have typos.
  CASE
    WHEN product_category_name IS NULL THEN 'Unknown'
    WHEN product_category_name = 'pc_gamer' THEN 'Pc gamer'
    WHEN product_category_name = 'portateis_cozinha_e_preparadores_de_alimentos' THEN 'Portable kitchen and food preparers'
    ELSE concat(upper(left(fixed, 1)), substring(replace(fixed, '_', ' '), 2))
  END AS category
FROM (
  SELECT product_id, product_category_name,
    coalesce(replace(replace(replace(product_category_name_english, 'confort', 'comfort'), 'costruction', 'construction'), 'fashio_', 'fashion_'),
      product_category_name) AS fixed
  FROM workspace.olist_processed.valid_products
);

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_mart.dim_seller AS
SELECT seller_id, left(seller_id, 8) AS seller, seller_state
FROM workspace.olist_processed.valid_sellers;

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_mart.dim_date AS
SELECT d AS date, year(d) AS year, month(d) AS month, date_format(d, 'MMM yyyy') AS month_name,
  CAST(date_trunc('MONTH', d) AS DATE) AS month_start
FROM (SELECT explode(sequence(DATE '2016-09-01', DATE '2018-12-31')) AS d);

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_mart.fact_order_item AS
SELECT order_id, CAST(order_item_id AS INT) AS order_item_id, product_id, seller_id,
  price_amount AS price, freight_amount AS freight, shipping_limit_at
FROM workspace.olist_processed.valid_order_items;

-- COMMAND ----------

-- Items, payments and reviews are each reduced to one row per order before joining,
-- so nothing is counted twice.
CREATE OR REPLACE TABLE workspace.olist_mart.fact_order AS
WITH items AS (
  SELECT order_id, count(*) AS item_count, count(DISTINCT seller_id) AS seller_count,
    sum(price) AS sales, sum(freight) AS freight, max(shipping_limit_at) AS shipping_limit_at
  FROM workspace.olist_mart.fact_order_item GROUP BY order_id
),
payments AS (
  SELECT order_id, sum(payment_amount) AS paid, max_by(payment_type, payment_amount) AS main_payment_type
  FROM workspace.olist_processed.valid_payments GROUP BY order_id
),
reviews AS (
  -- If an order has several reviews, keep the latest one.
  SELECT order_id, score FROM workspace.olist_processed.valid_reviews
  QUALIFY row_number() OVER (PARTITION BY order_id ORDER BY answered_at DESC, review_id) = 1
),
joined AS (
  SELECT o.order_id, c.customer_unique_id, CAST(o.purchased_at AS DATE) AS purchase_date, o.purchased_at,
    o.order_status AS status, c.customer_state, initcap(c.customer_city) AS customer_city,
    coalesce(i.item_count, 0) AS item_count, coalesce(i.seller_count, 0) AS seller_count,
    coalesce(i.sales, 0) AS sales, coalesce(i.freight, 0) AS freight,
    p.paid, p.main_payment_type, r.score AS review_score,
    o.order_status NOT IN ('canceled', 'unavailable') AND i.order_id IS NOT NULL AS is_sale,
    o.order_status = 'delivered' AS is_delivered,
    o.shipped_at, o.delivered_at, o.estimated_date, i.shipping_limit_at
  FROM workspace.olist_processed.valid_orders o
  JOIN workspace.olist_processed.valid_customers c ON o.customer_id = c.customer_id
  LEFT JOIN items i ON o.order_id = i.order_id
  LEFT JOIN payments p ON o.order_id = p.order_id
  LEFT JOIN reviews r ON o.order_id = r.order_id
)
SELECT *,
  CASE WHEN is_delivered THEN timestampdiff(SECOND, purchased_at, delivered_at) / 86400 END AS delivery_days,
  -- The estimate is saved as midnight, so I compare dates and not times.
  CASE WHEN is_delivered THEN datediff(CAST(delivered_at AS DATE), estimated_date) END AS days_late,
  CASE WHEN is_delivered THEN CAST(delivered_at AS DATE) > estimated_date END AS is_late,
  CASE WHEN is_delivered THEN shipped_at > shipping_limit_at END AS seller_shipped_late
FROM joined;

-- COMMAND ----------

-- customer_id changes with every order, so a person is customer_unique_id.
CREATE OR REPLACE TABLE workspace.olist_mart.dim_customer AS
SELECT customer_unique_id,
  CASE WHEN count_if(is_sale) > 1 THEN 'Repeat' WHEN count_if(is_sale) = 1 THEN 'One-time' ELSE 'No completed sale' END AS customer_type
FROM workspace.olist_mart.fact_order GROUP BY customer_unique_id;

-- COMMAND ----------

SELECT 'fact_order' AS table_name, count(*) AS rows FROM workspace.olist_mart.fact_order
UNION ALL SELECT 'fact_order_item', count(*) FROM workspace.olist_mart.fact_order_item
UNION ALL SELECT 'dim_customer', count(*) FROM workspace.olist_mart.dim_customer
UNION ALL SELECT 'dim_product', count(*) FROM workspace.olist_mart.dim_product
UNION ALL SELECT 'dim_seller', count(*) FROM workspace.olist_mart.dim_seller
UNION ALL SELECT 'dim_date', count(*) FROM workspace.olist_mart.dim_date
ORDER BY table_name;
