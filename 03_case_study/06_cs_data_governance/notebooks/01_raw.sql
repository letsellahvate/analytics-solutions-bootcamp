-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 1. Raw layer
-- MAGIC Loads the Olist CSV files as they are. Every column stays as text, so a bad value is kept and checked later instead of silently becoming empty.
-- MAGIC
-- MAGIC First upload the CSV files to `/Volumes/workspace/olist_raw/files`. I left out geolocation because state and city are enough for the dashboard.

-- COMMAND ----------

CREATE SCHEMA IF NOT EXISTS workspace.olist_raw;
CREATE SCHEMA IF NOT EXISTS workspace.olist_processed;
CREATE SCHEMA IF NOT EXISTS workspace.olist_mart;
CREATE VOLUME IF NOT EXISTS workspace.olist_raw.files;

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_raw.orders AS
SELECT *, _metadata.file_name AS source_file, current_timestamp() AS ingested_at
FROM read_files('/Volumes/workspace/olist_raw/files/olist_orders_dataset.csv',
  format => 'csv', header => true, inferColumnTypes => false,
  multiLine => true, escape => '"', schemaEvolutionMode => 'none');

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_raw.order_items AS
SELECT *, _metadata.file_name AS source_file, current_timestamp() AS ingested_at
FROM read_files('/Volumes/workspace/olist_raw/files/olist_order_items_dataset.csv',
  format => 'csv', header => true, inferColumnTypes => false,
  multiLine => true, escape => '"', schemaEvolutionMode => 'none');

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_raw.customers AS
SELECT *, _metadata.file_name AS source_file, current_timestamp() AS ingested_at
FROM read_files('/Volumes/workspace/olist_raw/files/olist_customers_dataset.csv',
  format => 'csv', header => true, inferColumnTypes => false,
  multiLine => true, escape => '"', schemaEvolutionMode => 'none');

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_raw.products AS
SELECT *, _metadata.file_name AS source_file, current_timestamp() AS ingested_at
FROM read_files('/Volumes/workspace/olist_raw/files/olist_products_dataset.csv',
  format => 'csv', header => true, inferColumnTypes => false,
  multiLine => true, escape => '"', schemaEvolutionMode => 'none');

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_raw.sellers AS
SELECT *, _metadata.file_name AS source_file, current_timestamp() AS ingested_at
FROM read_files('/Volumes/workspace/olist_raw/files/olist_sellers_dataset.csv',
  format => 'csv', header => true, inferColumnTypes => false,
  multiLine => true, escape => '"', schemaEvolutionMode => 'none');

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_raw.payments AS
SELECT *, _metadata.file_name AS source_file, current_timestamp() AS ingested_at
FROM read_files('/Volumes/workspace/olist_raw/files/olist_order_payments_dataset.csv',
  format => 'csv', header => true, inferColumnTypes => false,
  multiLine => true, escape => '"', schemaEvolutionMode => 'none');

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_raw.reviews AS
SELECT *, _metadata.file_name AS source_file, current_timestamp() AS ingested_at
FROM read_files('/Volumes/workspace/olist_raw/files/olist_order_reviews_dataset.csv',
  format => 'csv', header => true, inferColumnTypes => false,
  multiLine => true, escape => '"', schemaEvolutionMode => 'none');

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_raw.category_translation AS
SELECT *, _metadata.file_name AS source_file, current_timestamp() AS ingested_at
FROM read_files('/Volumes/workspace/olist_raw/files/product_category_name_translation.csv',
  format => 'csv', header => true, inferColumnTypes => false,
  multiLine => true, escape => '"', schemaEvolutionMode => 'none');

-- COMMAND ----------

SELECT 'orders' AS table_name, count(*) AS rows FROM workspace.olist_raw.orders
UNION ALL SELECT 'order_items' AS table_name, count(*) AS rows FROM workspace.olist_raw.order_items
UNION ALL SELECT 'customers' AS table_name, count(*) AS rows FROM workspace.olist_raw.customers
UNION ALL SELECT 'products' AS table_name, count(*) AS rows FROM workspace.olist_raw.products
UNION ALL SELECT 'sellers' AS table_name, count(*) AS rows FROM workspace.olist_raw.sellers
UNION ALL SELECT 'payments' AS table_name, count(*) AS rows FROM workspace.olist_raw.payments
UNION ALL SELECT 'reviews' AS table_name, count(*) AS rows FROM workspace.olist_raw.reviews
UNION ALL SELECT 'category_translation' AS table_name, count(*) AS rows FROM workspace.olist_raw.category_translation
ORDER BY table_name;
