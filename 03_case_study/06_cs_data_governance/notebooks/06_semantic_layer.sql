-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 6. Semantic layer
-- MAGIC Two views with plain names, ready for the operational dashboard. They join the facts and dimensions, so dashboard users never need to.
-- MAGIC
-- MAGIC - `orders_report`: one row per order. Use it for sales, customers, delivery and reviews.
-- MAGIC - `order_items_report`: one row per item. Use it for categories and sellers.
-- MAGIC
-- MAGIC Both cover January 2017 to August 2018, because the months outside that are incomplete.

-- COMMAND ----------

CREATE OR REPLACE VIEW workspace.olist_mart.orders_report AS
SELECT
  o.order_id AS `Order ID`,
  o.customer_unique_id AS `Customer ID`,
  o.purchase_date AS `Order date`,
  d.month_start AS `Order month`,
  initcap(o.status) AS `Order status`,
  o.customer_state AS `Customer state`,
  o.customer_city AS `Customer city`,
  c.customer_type AS `Customer type`,
  initcap(replace(o.main_payment_type, '_', ' ')) AS `Payment type`,
  o.item_count AS `Items`,
  o.seller_count AS `Sellers`,
  CASE WHEN o.is_sale THEN o.sales END AS `Sales`,
  CASE WHEN o.is_sale THEN o.order_id END AS `Sale order ID`,
  CASE WHEN o.is_sale THEN o.customer_unique_id END AS `Buyer ID`,
  CASE WHEN o.is_sale AND c.customer_type = 'Repeat' THEN o.customer_unique_id END AS `Repeat buyer ID`,
  o.review_score AS `Review score`,
  CASE WHEN o.review_score <= 2 THEN 1 WHEN o.review_score IS NOT NULL THEN 0 END AS `Low review`,
  round(o.delivery_days, 1) AS `Delivery days`,
  CAST(o.is_late AS INT) AS `Late`,
  CASE
    WHEN NOT o.is_delivered THEN 'Not delivered'
    WHEN o.days_late <= 0 THEN '1. On time'
    WHEN o.days_late <= 3 THEN '2. 1-3 days late'
    WHEN o.days_late <= 7 THEN '3. 4-7 days late'
    ELSE '4. 8+ days late'
  END AS `Delivery result`,
  CASE WHEN o.is_late THEN IF(o.seller_shipped_late, 'Seller shipped late', 'Seller shipped on time') END AS `Late order cause`
FROM workspace.olist_mart.fact_order o
JOIN workspace.olist_mart.dim_customer c ON o.customer_unique_id = c.customer_unique_id
JOIN workspace.olist_mart.dim_date d ON o.purchase_date = d.date
WHERE d.month_start BETWEEN '2017-01-01' AND '2018-08-01';

-- COMMAND ----------

CREATE OR REPLACE VIEW workspace.olist_mart.order_items_report AS
SELECT
  i.order_id AS `Order ID`,
  i.order_item_id AS `Item number`,
  o.purchase_date AS `Order date`,
  d.month_start AS `Order month`,
  o.customer_state AS `Customer state`,
  p.category AS `Product category`,
  s.seller AS `Seller`,
  s.seller_state AS `Seller state`,
  CASE WHEN o.is_sale THEN i.price END AS `Sales`,
  CASE WHEN o.is_sale THEN i.order_id END AS `Sale order ID`,
  -- Used to count each order once per category or seller
  CASE WHEN o.is_delivered THEN i.order_id END AS `Delivered order ID`,
  CASE WHEN o.is_late THEN i.order_id END AS `Late order ID`
FROM workspace.olist_mart.fact_order_item i
JOIN workspace.olist_mart.fact_order o ON i.order_id = o.order_id
JOIN workspace.olist_mart.dim_product p ON i.product_id = p.product_id
JOIN workspace.olist_mart.dim_seller s ON i.seller_id = s.seller_id
JOIN workspace.olist_mart.dim_date d ON o.purchase_date = d.date
WHERE d.month_start BETWEEN '2017-01-01' AND '2018-08-01';

-- COMMAND ----------

SELECT count(DISTINCT `Sale order ID`) AS orders, sum(`Sales`) AS sales,
  round(sum(`Sales`) / count(DISTINCT `Sale order ID`), 2) AS average_order,
  count(DISTINCT `Buyer ID`) AS customers, round(100 * avg(`Late`), 2) AS late_percent,
  round(avg(`Review score`), 2) AS average_review
FROM workspace.olist_mart.orders_report;
