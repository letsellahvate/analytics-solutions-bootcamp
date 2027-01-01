-- Each check counts bad rows. Every one must be 0.
SELECT * FROM (VALUES
    ('fact_order has one row per order', (SELECT abs(count(*) - count(DISTINCT order_id)) FROM fact_order)),
    ('no orders lost or added', (SELECT abs((SELECT count(*) FROM raw.orders) - (SELECT count(*) FROM fact_order)))),
    ('fact_order_item has one row per item', (SELECT count(*) - count(DISTINCT (order_id, order_item_id)) FROM fact_order_item)),
    ('no items lost or added', (SELECT abs((SELECT count(*) FROM raw.order_items) - (SELECT count(*) FROM fact_order_item)))),
    ('dim_product is unique', (SELECT count(*) - count(DISTINCT product_id) FROM dim_product)),
    ('dim_seller is unique', (SELECT count(*) - count(DISTINCT seller_id) FROM dim_seller)),
    ('dim_customer is unique', (SELECT count(*) - count(DISTINCT customer_unique_id) FROM dim_customer)),
    ('every item has an order', (SELECT count(*) FROM fact_order_item ANTI JOIN fact_order USING (order_id))),
    ('every item has a product', (SELECT count(*) FROM fact_order_item ANTI JOIN dim_product USING (product_id))),
    ('every item has a seller', (SELECT count(*) FROM fact_order_item ANTI JOIN dim_seller USING (seller_id))),
    ('every order has a customer', (SELECT count(*) FROM fact_order ANTI JOIN dim_customer USING (customer_unique_id))),
    ('every order has a date', (SELECT count(*) FROM fact_order o ANTI JOIN dim_date d ON o.purchased_at::DATE = d.date)),
    ('every product has a category', (SELECT count(*) FROM dim_product WHERE category IS NULL)),
    ('sales match the raw file', (SELECT (abs((SELECT sum(sales) FROM fact_order) - (SELECT sum(price::DECIMAL(10, 2)) FROM raw.order_items)) > 0)::INT)),
    ('freight matches the raw file', (SELECT (abs((SELECT sum(freight) FROM fact_order) - (SELECT sum(freight_value::DECIMAL(10, 2)) FROM raw.order_items)) > 0)::INT)),
    ('payments match the raw file', (SELECT (abs((SELECT sum(payment_value) FROM fact_order) - (SELECT sum(payment_value::DECIMAL(10, 2)) FROM raw.order_payments)) > 0)::INT)),
    ('review scores are 1 to 5', (SELECT count(*) FROM fact_order WHERE review_score NOT BETWEEN 1 AND 5)),
    ('no delivery before purchase', (SELECT count(*) FROM fact_order WHERE delivery_days < 0)),
    ('prices are above zero', (SELECT count(*) FROM fact_order_item WHERE price <= 0))
) t(check_name, bad_rows);
