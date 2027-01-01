-- Queries behind docs/business_questions.md.
-- Scope: complete months only, January 2017 to August 2018 (same as the dashboard).

CREATE TEMP VIEW orders AS
SELECT o.*, c.customer_type
FROM fact_order o JOIN dim_customer c USING (customer_unique_id)
WHERE order_month BETWEEN '2017-01-01' AND '2018-08-01';
CREATE TEMP VIEW sales AS SELECT * FROM orders WHERE is_sale;
CREATE TEMP VIEW delivered AS SELECT * FROM orders WHERE is_delivered;
CREATE TEMP VIEW sale_items AS
SELECT i.*, p.category FROM fact_order_item i
JOIN sales USING (order_id) JOIN dim_product p USING (product_id);
-- One row per order and category / seller, so orders with several items count once.
CREATE TEMP VIEW delivered_category AS
SELECT * FROM (SELECT DISTINCT order_id, category FROM fact_order_item JOIN dim_product USING (product_id))
JOIN delivered USING (order_id);
CREATE TEMP VIEW delivered_seller AS
SELECT * FROM (SELECT DISTINCT order_id, seller_id FROM fact_order_item) JOIN delivered USING (order_id);

-- name: 5.1 Overall KPIs
SELECT count(*) AS orders, sum(sales) AS sales, round(avg(sales), 2) AS average_order,
    median(sales) AS median_order, round(avg(sales + freight), 2) AS average_with_freight,
    count(DISTINCT customer_unique_id) AS customers FROM sales;

-- name: 5.1 Orders and sales by month
SELECT order_month, count(*) AS orders, sum(sales) AS sales FROM sales GROUP BY 1 ORDER BY 1;

-- name: 5.1 January to August, 2017 and 2018
SELECT year(order_month) AS year, count(*) AS orders, sum(sales) AS sales
FROM sales WHERE month(order_month) <= 8 GROUP BY 1 ORDER BY 1;

-- name: 5.1 Order status
SELECT status, count(*) AS orders, round(100 * count(*) / sum(count(*)) OVER (), 2) AS percent
FROM orders GROUP BY 1 ORDER BY 2 DESC;

-- name: 5.2 Top states
SELECT state, count(DISTINCT customer_unique_id) AS customers, count(*) AS orders, sum(sales) AS sales,
    round(100 * sum(sales) / sum(sum(sales)) OVER (), 1) AS percent_of_sales
FROM sales GROUP BY 1 ORDER BY sales DESC, 1 LIMIT 10;

-- name: 5.2 Top cities
SELECT city, state, count(DISTINCT customer_unique_id) AS customers, count(*) AS orders, sum(sales) AS sales
FROM sales GROUP BY 1, 2 ORDER BY sales DESC, 1 LIMIT 5;

-- name: 5.2 One-time and repeat customers
SELECT customer_type, count(DISTINCT customer_unique_id) AS customers,
    round(100 * count(DISTINCT customer_unique_id) / sum(count(DISTINCT customer_unique_id)) OVER (), 1) AS percent,
    count(*) AS orders, round(100 * sum(sales) / sum(sum(sales)) OVER (), 1) AS percent_of_sales,
    round(avg(sales), 2) AS average_order, round(avg(review_score), 2) AS average_review,
    round(sum(sales) / count(DISTINCT customer_unique_id), 2) AS spend_per_customer
FROM sales GROUP BY 1 ORDER BY 2 DESC;

-- name: 5.2 Days between first and second order
WITH ordered AS (
    SELECT date_diff('day', lag(purchased_at) OVER w, purchased_at) AS gap, row_number() OVER w AS n
    FROM sales WINDOW w AS (PARTITION BY customer_unique_id ORDER BY purchased_at, order_id)
)
SELECT count(*) AS customers, median(gap) AS median_days,
    round(100 * avg((gap = 0)::INT), 1) AS percent_within_a_day FROM ordered WHERE n = 2;

-- name: 5.3 Top categories
SELECT category, count(DISTINCT order_id) AS orders, sum(price) AS sales,
    round(100 * sum(price) / sum(sum(price)) OVER (), 1) AS percent_of_sales
FROM sale_items GROUP BY 1 ORDER BY sales DESC, 1 LIMIT 10;

-- name: 5.3 Highest and lowest sales per order by category (100+ orders)
WITH c AS (
    SELECT category, count(DISTINCT order_id) AS orders,
        round(sum(price) / count(DISTINCT order_id), 2) AS sales_per_order
    FROM sale_items GROUP BY 1 HAVING orders >= 100
)
(SELECT * FROM c ORDER BY sales_per_order DESC, 1 LIMIT 5)
UNION ALL (SELECT * FROM c ORDER BY sales_per_order, 1 LIMIT 5);

-- name: 5.3 Top sellers
SELECT seller_id, count(DISTINCT order_id) AS orders, sum(price) AS sales,
    round(100 * sum(price) / sum(sum(price)) OVER (), 1) AS percent_of_sales
FROM sale_items GROUP BY 1 ORDER BY sales DESC, 1 LIMIT 5;

-- name: 5.3 Share of sales from the top 20%
WITH totals AS (
    SELECT 'categories' AS kind, category AS name, sum(price) AS sales FROM sale_items GROUP BY 2
    UNION ALL SELECT 'products', product_id, sum(price) FROM sale_items GROUP BY 2
    UNION ALL SELECT 'sellers', seller_id, sum(price) FROM sale_items GROUP BY 2
), ranked AS (
    SELECT *, row_number() OVER (PARTITION BY kind ORDER BY sales DESC) AS position,
        count(*) OVER (PARTITION BY kind) AS members FROM totals
)
SELECT kind, max(members) AS members,
    round(100 * sum(sales) FILTER (position <= round(members * 0.2)) / sum(sales), 1) AS top_20_percent_share,
    round(100 * sum(sales) FILTER (position <= 10) / sum(sales), 1) AS top_10_share
FROM ranked GROUP BY 1 ORDER BY 1;

-- name: 5.4 Delivery time and late rate
SELECT count(*) AS delivered, median(delivery_days) AS median_days, avg(delivery_days) AS average_days,
    quantile_cont(delivery_days, 0.9) AS slowest_10_percent_over, avg(estimated_days) AS average_promised,
    sum(is_late::INT) AS late_orders, 100 * avg(is_late::INT) AS late_percent,
    median(delay_days) FILTER (is_late) AS median_delay FROM delivered;

-- name: 5.4 Late rate by state (300+ orders)
SELECT state, count(*) AS delivered, sum(is_late::INT) AS late_orders,
    round(100 * avg(is_late::INT), 1) AS late_percent,
    round(100 * sum(is_late::INT) / sum(sum(is_late::INT)) OVER (), 1) AS percent_of_all_late,
    round(100 * count(*) / sum(count(*)) OVER (), 1) AS percent_of_delivered
FROM delivered GROUP BY 1 QUALIFY count(*) >= 300 ORDER BY late_percent DESC, 1;

-- name: 5.4 Late rate by category (300+ orders)
SELECT category, count(*) AS delivered, round(100 * avg(is_late::INT), 1) AS late_percent
FROM delivered_category GROUP BY 1 HAVING count(*) >= 300 ORDER BY 3 DESC, 1 LIMIT 5;

-- name: 5.4 Late rate by seller (100+ orders)
SELECT seller_id, count(*) AS delivered, round(100 * avg(is_late::INT), 1) AS late_percent,
    round(100 * avg(seller_shipped_late::INT), 1) AS shipped_late_percent, round(avg(review_score), 2) AS average_review
FROM delivered_seller GROUP BY 1 HAVING count(*) >= 100 ORDER BY 3 DESC, 1 LIMIT 5;

-- name: 5.4 Late rate and time by month
SELECT order_month, round(100 * avg(is_late::INT), 1) AS late_percent,
    round(avg(date_diff('hour', purchased_at, shipped_at) / 24.0), 1) AS seller_days,
    round(avg(date_diff('hour', shipped_at, delivered_at) / 24.0), 1) AS carrier_days,
    round(avg(estimated_days), 1) AS promised_days
FROM delivered GROUP BY 1 ORDER BY 1;

-- name: 5.4 Did the seller ship late?
SELECT seller_shipped_late, count(*) AS delivered, sum(is_late::INT) AS late_orders,
    round(100 * avg(is_late::INT), 1) AS late_percent
FROM delivered WHERE seller_shipped_late IS NOT NULL GROUP BY 1 ORDER BY 1;

-- name: 5.5 Review scores
SELECT review_score, count(*) AS orders, round(100 * count(*) / sum(count(*)) OVER (), 1) AS percent
FROM sales WHERE review_score IS NOT NULL GROUP BY 1 ORDER BY 1;

-- name: 5.5 Reviews by category (300+ reviews)
WITH c AS (
    SELECT category, count(review_score) AS reviews, round(avg(review_score), 2) AS average_review
    FROM delivered_category GROUP BY 1 HAVING reviews >= 300
)
(SELECT * FROM c ORDER BY average_review DESC, 1 LIMIT 4)
UNION ALL (SELECT * FROM c ORDER BY average_review, 1 LIMIT 4);

-- name: 5.5 Reviews by seller (100+ reviews)
WITH s AS (
    SELECT seller_id, count(review_score) AS reviews, round(avg(review_score), 2) AS average_review,
        round(100 * avg(is_late::INT), 1) AS late_percent
    FROM delivered_seller GROUP BY 1 HAVING reviews >= 100
)
(SELECT * FROM s ORDER BY average_review DESC, 1 LIMIT 3)
UNION ALL (SELECT * FROM s ORDER BY average_review, 1 LIMIT 3);

-- name: 5.5 Reviews by delay
SELECT CASE WHEN delay_days <= 0 THEN 'on time' WHEN delay_days <= 3 THEN 'late 1-3 days'
    WHEN delay_days <= 7 THEN 'late 4-7 days' ELSE 'late 8+ days' END AS delivery,
    count(review_score) AS reviews, round(avg(review_score), 2) AS average_review,
    round(100 * avg((review_score <= 2)::INT), 1) AS low_review_percent
FROM delivered GROUP BY 1 ORDER BY average_review DESC;

-- name: 5.5 All late orders compared with on time
SELECT is_late, count(review_score) AS reviews, round(avg(review_score), 2) AS average_review,
    round(100 * avg((review_score <= 2)::INT), 1) AS low_review_percent,
    round(100 * sum((review_score <= 2)::INT) / sum(sum((review_score <= 2)::INT)) OVER (), 1) AS percent_of_low_reviews
FROM delivered GROUP BY 1 ORDER BY 1;

-- name: 5.5 Other factors, on-time orders only
SELECT 'one seller' AS orders_with, count(review_score) AS reviews, round(100 * avg((review_score <= 2)::INT), 1) AS low_review_percent
FROM delivered WHERE NOT is_late AND seller_count = 1
UNION ALL SELECT 'more than one seller', count(review_score), round(100 * avg((review_score <= 2)::INT), 1)
FROM delivered WHERE NOT is_late AND seller_count > 1
UNION ALL SELECT 'one item', count(review_score), round(100 * avg((review_score <= 2)::INT), 1)
FROM delivered WHERE NOT is_late AND item_count = 1
UNION ALL SELECT 'three or more items', count(review_score), round(100 * avg((review_score <= 2)::INT), 1)
FROM delivered WHERE NOT is_late AND item_count >= 3
UNION ALL SELECT 'three or more items, one seller', count(review_score), round(100 * avg((review_score <= 2)::INT), 1)
FROM delivered WHERE NOT is_late AND item_count >= 3 AND seller_count = 1
UNION ALL SELECT 'delivery in 7 days or less', count(review_score), round(100 * avg((review_score <= 2)::INT), 1)
FROM delivered WHERE NOT is_late AND delivery_days <= 7
UNION ALL SELECT 'delivery over 21 days', count(review_score), round(100 * avg((review_score <= 2)::INT), 1)
FROM delivered WHERE NOT is_late AND delivery_days > 21;
