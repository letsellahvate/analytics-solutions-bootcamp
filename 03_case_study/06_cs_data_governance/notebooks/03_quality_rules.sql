-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 3. Data quality rules
-- MAGIC Each rule either **quarantines** the record or gives a **warning**.
-- MAGIC
-- MAGIC - **Quarantine:** the record is wrong in a way that would change a dashboard number, so it can't be trusted.
-- MAGIC - **Warning:** the record is odd, but its numbers can still be used. It stays valid and is counted, so someone can check it.

-- COMMAND ----------

CREATE OR REPLACE TABLE workspace.olist_processed.dq_rules AS
SELECT * FROM VALUES
  ('ORD-01', 'Completeness',   'orders', 'order_id, customer_id, order_purchase_timestamp', 'Must not be empty', 'Without these, the order cannot be counted or dated', 'Quarantine'),
  ('ORD-02', 'Uniqueness',     'orders', 'order_id', 'Must appear only once', 'A repeated order would count sales twice', 'Quarantine'),
  ('ORD-03', 'Validity',       'orders', 'order_status', 'Must be one of the 8 known statuses', 'The status decides what counts as a sale', 'Quarantine'),
  ('ORD-04', 'Validity',       'orders', 'all date fields', 'Must be a real date if filled in', 'Bad dates break the delivery numbers', 'Quarantine'),
  ('ORD-05', 'Completeness',   'orders', 'order_delivered_customer_date', 'Must be filled in if the status is delivered', 'We cannot tell if the order was late', 'Quarantine'),
  ('ORD-06', 'Consistency',    'orders', 'order_delivered_carrier_date', 'Must not be before the purchase', 'A parcel cannot be shipped before it is bought', 'Quarantine'),
  ('ORD-07', 'Consistency',    'orders', 'order_delivered_customer_date', 'Must not be before the purchase or the carrier date', 'A parcel cannot arrive before it is shipped', 'Quarantine'),
  ('ORD-08', 'Integrity',      'orders', 'customer_id', 'Must exist in valid customers', 'The order needs a customer and a state', 'Quarantine'),
  ('ORD-09', 'Completeness',   'orders', 'order_id', 'Shipped, invoiced and delivered orders must have items', 'These should have a sale value', 'Quarantine'),
  ('ORD-10', 'Consistency',    'orders', 'order_delivered_carrier_date', 'Should not be before the payment approval', 'Sellers may ship while the payment is still being approved, so this is odd but possible', 'Warning'),
  ('ORD-11', 'Consistency',    'orders', 'order_status', 'Only delivered orders should have a delivery date', 'The order may have been canceled after it arrived', 'Warning'),
  ('ORD-12', 'Reasonability',  'orders', 'order_delivered_customer_date', 'Should be within 120 days of the purchase', 'Very slow, but it can really happen', 'Warning'),
  ('ORD-13', 'Consistency',    'orders', 'payment total', 'Should be within R$ 1 of price plus freight', 'Sales use item prices, so they are not affected. The gap could be interest', 'Warning'),
  ('ITM-01', 'Completeness',   'order_items', 'order_id, order_item_id, product_id, seller_id', 'Must not be empty', 'Needed to link the sale to a product and a seller', 'Quarantine'),
  ('ITM-02', 'Uniqueness',     'order_items', 'order_id + order_item_id', 'Must appear only once', 'A repeated item would count sales twice', 'Quarantine'),
  ('ITM-03', 'Reasonability',  'order_items', 'price, freight_value', 'Price must be above 0 and freight must not be negative', 'Wrong amounts change the sales total', 'Quarantine'),
  ('ITM-04', 'Integrity',      'order_items', 'product_id, seller_id', 'Must exist in valid products and sellers', 'The sale would have no category or seller', 'Quarantine'),
  ('ITM-05', 'Integrity',      'order_items', 'order_id', 'Must belong to a valid order', 'If the order is not trusted, its items are not either', 'Quarantine'),
  ('ITM-06', 'Reasonability',  'order_items', 'shipping_limit_date', 'Should be within 90 days of the purchase', 'Some limits are in 2020, but this does not change sales', 'Warning'),
  ('CUS-01', 'Completeness',   'customers', 'customer_id, customer_unique_id', 'Must not be empty', 'Needed to count people and repeat buyers', 'Quarantine'),
  ('CUS-02', 'Uniqueness',     'customers', 'customer_id', 'Must appear only once', 'A repeated customer would copy their orders', 'Quarantine'),
  ('CUS-03', 'Validity',       'customers', 'customer_state', 'Must be one of the 27 Brazilian states', 'Used in the state filter and charts', 'Quarantine'),
  ('PRD-01', 'Completeness',   'products', 'product_id', 'Must not be empty', 'Needed to link sales to products', 'Quarantine'),
  ('PRD-02', 'Uniqueness',     'products', 'product_id', 'Must appear only once', 'A repeated product would count sales twice', 'Quarantine'),
  ('PRD-03', 'Completeness',   'products', 'product_category_name', 'Should be filled in', 'The sale is still real, so it is shown as Unknown', 'Warning'),
  ('PRD-04', 'Integrity',      'products', 'product_category_name', 'Should have an English translation', 'Two categories are missing from the translation file', 'Warning'),
  ('SEL-01', 'Completeness',   'sellers', 'seller_id', 'Must not be empty', 'Needed to link sales to sellers', 'Quarantine'),
  ('SEL-02', 'Uniqueness',     'sellers', 'seller_id', 'Must appear only once', 'A repeated seller would count sales twice', 'Quarantine'),
  ('SEL-03', 'Validity',       'sellers', 'seller_state', 'Must be one of the 27 Brazilian states', 'Used to group sellers', 'Quarantine'),
  ('SEL-04', 'Validity',       'sellers', 'seller_city', 'Should be a city name only', 'Some have a state, a number or an email. The dashboard does not use seller city', 'Warning'),
  ('PAY-01', 'Uniqueness',     'payments', 'order_id + payment_sequential', 'Must not be empty and must appear only once', 'A repeated payment would count money twice', 'Quarantine'),
  ('PAY-02', 'Validity',       'payments', 'payment_type', 'Must be credit_card, boleto, voucher or debit_card', 'not_defined does not tell us how they paid', 'Quarantine'),
  ('PAY-03', 'Reasonability',  'payments', 'payment_value', 'Must be above 0', 'A payment of zero is not a payment', 'Quarantine'),
  ('PAY-04', 'Integrity',      'payments', 'order_id', 'Must belong to a valid order', 'If the order is not trusted, its payments are not either', 'Quarantine'),
  ('REV-01', 'Validity',       'reviews', 'review_score', 'Must be 1 to 5', 'Used for the average review', 'Quarantine'),
  ('REV-02', 'Uniqueness',     'reviews', 'review_id', 'Must belong to one order only', 'The same answer would count more than once, and we cannot tell which order it is about', 'Quarantine'),
  ('REV-03', 'Consistency',    'reviews', 'review_creation_date', 'Must not be before the purchase', 'Nobody can review an order they have not made yet', 'Quarantine'),
  ('REV-04', 'Integrity',      'reviews', 'order_id', 'Must belong to a valid order', 'If the order is not trusted, its review is not either', 'Quarantine')
AS t(rule_id, dimension, table_name, field, rule, reason, action);

-- COMMAND ----------

SELECT action, dimension, count(*) AS rules FROM workspace.olist_processed.dq_rules GROUP BY action, dimension ORDER BY action, rules DESC;
