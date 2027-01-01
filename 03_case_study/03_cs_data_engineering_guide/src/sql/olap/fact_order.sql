-- fact_order: one row per customer order line.

-- 1. Create the table, on the first run only.
CREATE TABLE IF NOT EXISTS fact_order (
    order_line_id               INTEGER PRIMARY KEY
    ,order_id                   INTEGER NOT NULL
    -- When items are missing, they move to a new order. backorder_order_id is that new
    -- order, and is_backorder marks the new order itself.
    ,backorder_order_id         INTEGER
    ,is_backorder               BOOLEAN NOT NULL
    ,order_date_key             INTEGER NOT NULL REFERENCES dim_date (date_key)
    ,expected_delivery_date_key INTEGER NOT NULL REFERENCES dim_date (date_key)
    ,customer_key               INTEGER NOT NULL REFERENCES dim_customer (customer_key)
    ,city_key                   INTEGER NOT NULL REFERENCES dim_city (city_key)
    ,salesperson_key            INTEGER NOT NULL REFERENCES dim_employee (employee_key)
    ,picker_key                 INTEGER NOT NULL REFERENCES dim_employee (employee_key)
    ,stock_item_key             INTEGER NOT NULL REFERENCES dim_stock_item (stock_item_key)
    ,quantity                   INTEGER NOT NULL
    ,picked_quantity            INTEGER NOT NULL
    ,unit_price                 DECIMAL(18,2) NOT NULL
    ,tax_rate                   DECIMAL(18,3) NOT NULL
    ,amount_excluding_tax       DECIMAL(18,2) NOT NULL
    ,tax_amount                 DECIMAL(18,2) NOT NULL
    ,amount_including_tax       DECIMAL(18,2) NOT NULL
);

-- 2. Staging: swap the source IDs for dimension keys. No match becomes -1, "Unknown".
--    The customer join also checks the dates, to pick the version valid on the order date.
CREATE OR REPLACE TEMP TABLE stg_order AS
WITH order_lines AS (
    SELECT
        *
        ,CAST(Quantity * UnitPrice AS DECIMAL(18,2))                    AS amount
        ,CAST(Quantity * UnitPrice * TaxRate * 0.01 AS DECIMAL(18,2))   AS tax
    FROM asb_oltp.sales.order_lines
)
SELECT
    l.OrderLineID                                               AS order_line_id
    ,o.OrderID                                                  AS order_id
    ,o.BackorderOrderID                                         AS backorder_order_id
    ,b.BackorderOrderID IS NOT NULL                             AS is_backorder
    ,CAST(STRFTIME(o.OrderDate, '%Y%m%d') AS INTEGER)           AS order_date_key
    ,CAST(STRFTIME(o.ExpectedDeliveryDate, '%Y%m%d') AS INTEGER) AS expected_delivery_date_key
    ,COALESCE(c.customer_key, -1)                               AS customer_key
    ,COALESCE(t.city_key, -1)                                   AS city_key
    ,COALESCE(e.employee_key, -1)                               AS salesperson_key
    ,COALESCE(p.employee_key, -1)                               AS picker_key
    ,COALESCE(i.stock_item_key, -1)                             AS stock_item_key
    ,l.Quantity                                                 AS quantity
    ,l.PickedQuantity                                           AS picked_quantity
    ,l.UnitPrice                                                AS unit_price
    ,l.TaxRate                                                  AS tax_rate
    ,l.amount                                                   AS amount_excluding_tax
    ,l.tax                                                      AS tax_amount
    ,l.amount + l.tax                                           AS amount_including_tax
FROM order_lines AS l
INNER JOIN asb_oltp.sales.orders AS o
    ON l.OrderID = o.OrderID
LEFT JOIN asb_oltp.sales.orders AS b
    ON o.OrderID = b.BackorderOrderID
LEFT JOIN asb_oltp.sales.customers AS s
    ON o.CustomerID = s.CustomerID
LEFT JOIN dim_customer AS c
    ON o.CustomerID = c.customer_id
    AND o.OrderDate BETWEEN c.effective_from AND c.effective_to
LEFT JOIN dim_city AS t
    ON s.DeliveryCityID = t.city_id
LEFT JOIN dim_employee AS e
    ON o.SalespersonPersonID = e.employee_id
LEFT JOIN dim_employee AS p
    ON o.PickedByPersonID = p.employee_id
LEFT JOIN dim_stock_item AS i
    ON l.StockItemID = i.stock_item_id;

-- 3. Update lines we already have. These are the columns that can change after an order
--    is placed: it gets picked, or its missing items move to a backorder.
UPDATE fact_order AS f
SET
    backorder_order_id = s.backorder_order_id
    ,picker_key        = s.picker_key
    ,picked_quantity   = s.picked_quantity
FROM stg_order AS s
WHERE f.order_line_id = s.order_line_id
    AND (
        f.backorder_order_id IS DISTINCT FROM s.backorder_order_id
        OR f.picker_key      IS DISTINCT FROM s.picker_key
        OR f.picked_quantity IS DISTINCT FROM s.picked_quantity
    );

-- 4. Insert lines we do not have yet.
INSERT INTO fact_order
SELECT s.*
FROM stg_order AS s
ANTI JOIN fact_order AS f
    ON s.order_line_id = f.order_line_id;
