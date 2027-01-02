-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 2. Data profiling
-- MAGIC I looked at the raw data first, so every rule is based on something I saw or something the dashboard needs.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Rows, duplicate keys and missing values

-- COMMAND ----------

SELECT 'orders' AS table_name, 'order_id' AS business_key, count(*) AS rows, count(*) - count(DISTINCT order_id) AS duplicate_keys FROM workspace.olist_raw.orders
UNION ALL SELECT 'order_items', 'order_id + order_item_id', count(*), count(*) - count(DISTINCT order_id, order_item_id) FROM workspace.olist_raw.order_items
UNION ALL SELECT 'customers', 'customer_id', count(*), count(*) - count(DISTINCT customer_id) FROM workspace.olist_raw.customers
UNION ALL SELECT 'products', 'product_id', count(*), count(*) - count(DISTINCT product_id) FROM workspace.olist_raw.products
UNION ALL SELECT 'sellers', 'seller_id', count(*), count(*) - count(DISTINCT seller_id) FROM workspace.olist_raw.sellers
UNION ALL SELECT 'payments', 'order_id + payment_sequential', count(*), count(*) - count(DISTINCT order_id, payment_sequential) FROM workspace.olist_raw.payments
UNION ALL SELECT 'reviews', 'review_id', count(*), count(*) - count(DISTINCT review_id) FROM workspace.olist_raw.reviews
ORDER BY table_name;

-- COMMAND ----------

SELECT 'orders.order_approved_at' AS field, count_if(order_approved_at IS NULL) AS missing FROM workspace.olist_raw.orders
UNION ALL SELECT 'orders.order_delivered_carrier_date', count_if(order_delivered_carrier_date IS NULL) FROM workspace.olist_raw.orders
UNION ALL SELECT 'orders.order_delivered_customer_date', count_if(order_delivered_customer_date IS NULL) FROM workspace.olist_raw.orders
UNION ALL SELECT 'products.product_category_name', count_if(product_category_name IS NULL) FROM workspace.olist_raw.products
UNION ALL SELECT 'reviews.review_score', count_if(review_score IS NULL) FROM workspace.olist_raw.reviews
ORDER BY missing DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Categories

-- COMMAND ----------

SELECT order_status, count(*) AS orders,
  count_if(order_delivered_customer_date IS NOT NULL) AS has_delivery_date,
  count_if(order_delivered_customer_date IS NULL) AS no_delivery_date
FROM workspace.olist_raw.orders GROUP BY order_status ORDER BY orders DESC;

-- COMMAND ----------

SELECT payment_type, count(*) AS payments, min(CAST(payment_value AS DECIMAL(10, 2))) AS lowest,
  max(CAST(payment_value AS DECIMAL(10, 2))) AS highest, count_if(CAST(payment_value AS DECIMAL(10, 2)) = 0) AS zero_value
FROM workspace.olist_raw.payments GROUP BY payment_type ORDER BY payments DESC;

-- COMMAND ----------

SELECT review_score, count(*) AS reviews FROM workspace.olist_raw.reviews GROUP BY review_score ORDER BY review_score;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Ranges

-- COMMAND ----------

SELECT min(order_purchase_timestamp) AS first_purchase, max(order_purchase_timestamp) AS last_purchase
FROM workspace.olist_raw.orders;

-- COMMAND ----------

SELECT min(CAST(price AS DECIMAL(10, 2))) AS lowest_price, max(CAST(price AS DECIMAL(10, 2))) AS highest_price,
  min(CAST(freight_value AS DECIMAL(10, 2))) AS lowest_freight, max(CAST(freight_value AS DECIMAL(10, 2))) AS highest_freight
FROM workspace.olist_raw.order_items;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Dates that contradict each other

-- COMMAND ----------

SELECT
  count_if(CAST(order_approved_at AS TIMESTAMP) < CAST(order_purchase_timestamp AS TIMESTAMP)) AS approved_before_purchase,
  count_if(CAST(order_delivered_carrier_date AS TIMESTAMP) < CAST(order_purchase_timestamp AS TIMESTAMP)) AS shipped_before_purchase,
  count_if(CAST(order_delivered_carrier_date AS TIMESTAMP) < CAST(order_approved_at AS TIMESTAMP)) AS shipped_before_approval,
  count_if(CAST(order_delivered_customer_date AS TIMESTAMP) < CAST(order_delivered_carrier_date AS TIMESTAMP)) AS delivered_before_shipped,
  count_if(timestampdiff(DAY, CAST(order_purchase_timestamp AS TIMESTAMP), CAST(order_delivered_customer_date AS TIMESTAMP)) > 120) AS over_120_days_to_deliver
FROM workspace.olist_raw.orders;

-- COMMAND ----------

SELECT count(*) AS reviews_before_purchase
FROM workspace.olist_raw.reviews r JOIN workspace.olist_raw.orders o ON r.order_id = o.order_id
WHERE CAST(r.review_creation_date AS DATE) < CAST(o.order_purchase_timestamp AS DATE);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Links between tables

-- COMMAND ----------

SELECT 'items without an order' AS problem, count(*) AS rows FROM workspace.olist_raw.order_items i LEFT ANTI JOIN workspace.olist_raw.orders o ON i.order_id = o.order_id
UNION ALL SELECT 'items without a product', count(*) FROM workspace.olist_raw.order_items i LEFT ANTI JOIN workspace.olist_raw.products p ON i.product_id = p.product_id
UNION ALL SELECT 'items without a seller', count(*) FROM workspace.olist_raw.order_items i LEFT ANTI JOIN workspace.olist_raw.sellers s ON i.seller_id = s.seller_id
UNION ALL SELECT 'orders without a customer', count(*) FROM workspace.olist_raw.orders o LEFT ANTI JOIN workspace.olist_raw.customers c ON o.customer_id = c.customer_id
UNION ALL SELECT 'payments without an order', count(*) FROM workspace.olist_raw.payments p LEFT ANTI JOIN workspace.olist_raw.orders o ON p.order_id = o.order_id
UNION ALL SELECT 'reviews without an order', count(*) FROM workspace.olist_raw.reviews r LEFT ANTI JOIN workspace.olist_raw.orders o ON r.order_id = o.order_id
UNION ALL SELECT 'canceled or unavailable orders without items', count(*) FROM workspace.olist_raw.orders o LEFT ANTI JOIN workspace.olist_raw.order_items i ON o.order_id = i.order_id WHERE order_status IN ('canceled', 'unavailable')
UNION ALL SELECT 'other orders without items', count(*) FROM workspace.olist_raw.orders o LEFT ANTI JOIN workspace.olist_raw.order_items i ON o.order_id = i.order_id WHERE order_status NOT IN ('canceled', 'unavailable')
ORDER BY rows DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Payments that don't match the order

-- COMMAND ----------

WITH items AS (
  SELECT order_id, sum(CAST(price AS DECIMAL(10, 2)) + CAST(freight_value AS DECIMAL(10, 2))) AS total
  FROM workspace.olist_raw.order_items GROUP BY order_id
), paid AS (
  SELECT order_id, sum(CAST(payment_value AS DECIMAL(10, 2))) AS total FROM workspace.olist_raw.payments GROUP BY order_id
)
SELECT count_if(abs(i.total - p.total) > 0.01) AS off_by_over_1_cent, count_if(abs(i.total - p.total) > 1) AS off_by_over_1_real,
  count_if(abs(i.total - p.total) > 10) AS off_by_over_10_reais
FROM items i JOIN paid p ON i.order_id = p.order_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Seller cities that are not clean names

-- COMMAND ----------

SELECT seller_city, count(*) AS sellers FROM workspace.olist_raw.sellers
WHERE seller_city RLIKE '[0-9@/,(\\\\]' GROUP BY seller_city ORDER BY seller_city;
