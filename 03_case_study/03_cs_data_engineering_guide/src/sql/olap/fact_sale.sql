-- fact_sale: one row per customer invoice line.

-- 1. Create the table, on the first run only.
--    delivery_date_key and days_invoice_to_delivery are blank until the sale is delivered.
CREATE TABLE IF NOT EXISTS fact_sale (
    invoice_line_id           INTEGER PRIMARY KEY
    ,invoice_id               INTEGER NOT NULL
    ,order_id                 INTEGER NOT NULL
    ,order_date_key           INTEGER NOT NULL REFERENCES dim_date (date_key)
    ,invoice_date_key         INTEGER NOT NULL REFERENCES dim_date (date_key)
    ,delivery_date_key        INTEGER REFERENCES dim_date (date_key)
    ,customer_key             INTEGER NOT NULL REFERENCES dim_customer (customer_key)
    ,city_key                 INTEGER NOT NULL REFERENCES dim_city (city_key)
    ,salesperson_key          INTEGER NOT NULL REFERENCES dim_employee (employee_key)
    ,stock_item_key           INTEGER NOT NULL REFERENCES dim_stock_item (stock_item_key)
    ,quantity                 INTEGER NOT NULL
    ,unit_price               DECIMAL(18,2) NOT NULL
    ,tax_rate                 DECIMAL(18,3) NOT NULL
    ,amount_excluding_tax     DECIMAL(18,2) NOT NULL
    ,tax_amount               DECIMAL(18,2) NOT NULL
    ,amount_including_tax     DECIMAL(18,2) NOT NULL
    ,profit                   DECIMAL(18,2) NOT NULL
    ,days_order_to_invoice    INTEGER NOT NULL
    ,days_invoice_to_delivery INTEGER
);

-- 2. Staging: swap the source IDs for dimension keys. No match becomes -1, "Unknown".
--    The customer join also checks the dates, to pick the version valid on the invoice date.
--    The source calls the line total including tax ExtendedPrice.
CREATE OR REPLACE TEMP TABLE stg_sale AS
SELECT
    l.InvoiceLineID                                         AS invoice_line_id
    ,v.InvoiceID                                            AS invoice_id
    ,v.OrderID                                              AS order_id
    ,CAST(STRFTIME(o.OrderDate, '%Y%m%d') AS INTEGER)       AS order_date_key
    ,CAST(STRFTIME(v.InvoiceDate, '%Y%m%d') AS INTEGER)     AS invoice_date_key
    ,CAST(STRFTIME(v.ConfirmedDeliveryTime, '%Y%m%d') AS INTEGER) AS delivery_date_key
    ,COALESCE(c.customer_key, -1)                           AS customer_key
    ,COALESCE(t.city_key, -1)                               AS city_key
    ,COALESCE(e.employee_key, -1)                           AS salesperson_key
    ,COALESCE(i.stock_item_key, -1)                         AS stock_item_key
    ,l.Quantity                                             AS quantity
    ,l.UnitPrice                                            AS unit_price
    ,l.TaxRate                                              AS tax_rate
    ,l.ExtendedPrice - l.TaxAmount                          AS amount_excluding_tax
    ,l.TaxAmount                                            AS tax_amount
    ,l.ExtendedPrice                                        AS amount_including_tax
    ,l.LineProfit                                           AS profit
    ,v.InvoiceDate - o.OrderDate                            AS days_order_to_invoice
    ,CAST(v.ConfirmedDeliveryTime AS DATE) - v.InvoiceDate  AS days_invoice_to_delivery
FROM asb_oltp.sales.invoice_lines AS l
INNER JOIN asb_oltp.sales.invoices AS v
    ON l.InvoiceID = v.InvoiceID
INNER JOIN asb_oltp.sales.orders AS o
    ON v.OrderID = o.OrderID
LEFT JOIN asb_oltp.sales.customers AS s
    ON v.CustomerID = s.CustomerID
LEFT JOIN dim_customer AS c
    ON v.CustomerID = c.customer_id
    AND v.InvoiceDate BETWEEN c.effective_from AND c.effective_to
LEFT JOIN dim_city AS t
    ON s.DeliveryCityID = t.city_id
LEFT JOIN dim_employee AS e
    ON v.SalespersonPersonID = e.employee_id
LEFT JOIN dim_stock_item AS i
    ON l.StockItemID = i.stock_item_id;

-- 3. Update lines we already have, once their delivery is confirmed.
UPDATE fact_sale AS f
SET
    delivery_date_key         = s.delivery_date_key
    ,days_invoice_to_delivery = s.days_invoice_to_delivery
FROM stg_sale AS s
WHERE f.invoice_line_id = s.invoice_line_id
    AND f.delivery_date_key IS DISTINCT FROM s.delivery_date_key;

-- 4. Insert lines we do not have yet.
INSERT INTO fact_sale
SELECT s.*
FROM stg_sale AS s
ANTI JOIN fact_sale AS f
    ON s.invoice_line_id = f.invoice_line_id;
