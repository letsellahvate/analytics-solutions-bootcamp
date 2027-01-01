-- Builds the star schema from the raw tables (schema: raw).
-- Sales = item price, without freight. Canceled and unavailable orders are not sales.

CREATE OR REPLACE TABLE dim_product AS
SELECT
    p.product_id,
    -- Two categories have no translation, so I translated them here.
    CASE
        WHEN p.product_category_name IS NULL THEN 'unknown'
        WHEN p.product_category_name = 'pc_gamer' THEN 'pc_gamer'
        WHEN p.product_category_name = 'portateis_cozinha_e_preparadores_de_alimentos'
            THEN 'portable_kitchen_and_food_preparers'
        -- Fix spelling mistakes in the translation file.
        ELSE replace(replace(replace(t.product_category_name_english,
            'confort', 'comfort'), 'costruction', 'construction'), 'fashio_', 'fashion_')
    END AS category
FROM raw.products p
LEFT JOIN raw.product_category_name_translation t USING (product_category_name);

CREATE OR REPLACE TABLE dim_seller AS
SELECT seller_id, seller_city AS city, seller_state AS state
FROM raw.sellers;

-- One row per order item
CREATE OR REPLACE TABLE fact_order_item AS
SELECT
    order_id, order_item_id, product_id, seller_id,
    price::DECIMAL(10, 2) AS price,
    freight_value::DECIMAL(10, 2) AS freight,
    shipping_limit_date
FROM raw.order_items;

-- One row per order. Items, payments and reviews are each reduced to
-- one row per order BEFORE joining, so nothing is counted twice.
CREATE OR REPLACE TABLE fact_order AS
WITH items AS (
    SELECT
        order_id,
        count(*) AS item_count,
        count(DISTINCT seller_id) AS seller_count,
        sum(price) AS sales,
        sum(freight) AS freight,
        max(shipping_limit_date) AS shipping_limit
    FROM fact_order_item
    GROUP BY order_id
),
payments AS (
    SELECT
        order_id,
        sum(payment_value)::DECIMAL(10, 2) AS payment_value,
        arg_max(payment_type, payment_value) AS main_payment_type,
        max(payment_installments) AS installments
    FROM raw.order_payments
    GROUP BY order_id
),
reviews AS (
    -- If an order has several reviews, keep the latest answer.
    SELECT order_id, review_score
    FROM raw.order_reviews
    QUALIFY row_number() OVER (
        PARTITION BY order_id ORDER BY review_answer_timestamp DESC, review_id
    ) = 1
),
joined AS (
    SELECT
        o.order_id,
        c.customer_unique_id,
        c.customer_city AS city,
        c.customer_state AS state,
        o.order_status AS status,
        o.order_purchase_timestamp AS purchased_at,
        date_trunc('month', o.order_purchase_timestamp)::DATE AS order_month,
        coalesce(i.item_count, 0) AS item_count,
        coalesce(i.seller_count, 0) AS seller_count,
        coalesce(i.sales, 0) AS sales,
        coalesce(i.freight, 0) AS freight,
        p.payment_value, p.main_payment_type, p.installments,
        r.review_score,
        (o.order_status NOT IN ('canceled', 'unavailable') AND i.order_id IS NOT NULL) AS is_sale,
        (o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL) AS is_delivered,
        o.order_delivered_carrier_date AS shipped_at,
        o.order_delivered_customer_date AS delivered_at,
        o.order_estimated_delivery_date::DATE AS estimated_date,
        i.shipping_limit
    FROM raw.orders o
    JOIN raw.customers c USING (customer_id)
    LEFT JOIN items i USING (order_id)
    LEFT JOIN payments p USING (order_id)
    LEFT JOIN reviews r USING (order_id)
)
SELECT
    *,
    CASE WHEN is_delivered THEN date_diff('second', purchased_at, delivered_at) / 86400.0 END AS delivery_days,
    date_diff('day', purchased_at::DATE, estimated_date) AS estimated_days,
    -- Compare dates, not times: the estimate is stored as midnight,
    -- so a parcel that arrives on the due date is on time.
    CASE WHEN is_delivered THEN date_diff('day', estimated_date, delivered_at::DATE) END AS delay_days,
    CASE WHEN is_delivered THEN delivered_at::DATE > estimated_date END AS is_late,
    CASE WHEN is_delivered THEN shipped_at > shipping_limit END AS seller_shipped_late
FROM joined;

-- One row per person. customer_id changes with every order, so it can't be used here.
CREATE OR REPLACE TABLE dim_customer AS
SELECT
    customer_unique_id,
    arg_max(city, purchased_at) AS city,
    arg_max(state, purchased_at) AS state,
    count(*) FILTER (is_sale) AS order_count,
    CASE
        WHEN count(*) FILTER (is_sale) > 1 THEN 'Repeat'
        WHEN count(*) FILTER (is_sale) = 1 THEN 'One-time'
        ELSE 'No completed sale'
    END AS customer_type
FROM fact_order
GROUP BY customer_unique_id;

CREATE OR REPLACE TABLE dim_date AS
SELECT
    d::DATE AS date, year(d) AS year, month(d) AS month,
    strftime(d, '%b %Y') AS month_name, date_trunc('month', d)::DATE AS month_start
FROM range(TIMESTAMP '2016-09-01', TIMESTAMP '2018-12-01', INTERVAL 1 DAY) t(d);
