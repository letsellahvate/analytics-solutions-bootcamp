-- Checks on the source database, run before anything reaches the warehouse.
-- Each line counts the rows that break a rule. A critical check must be 0, or the pipeline
-- stops. A warning is reported and the pipeline carries on.

-- Keys: not blank, no duplicates
SELECT 'critical' AS severity, 'orders: blank or duplicate key' AS check_name, COUNT(*) - COUNT(DISTINCT OrderID) AS failed_rows FROM asb_oltp.sales.orders
UNION ALL SELECT 'critical', 'order lines: blank or duplicate key', COUNT(*) - COUNT(DISTINCT OrderLineID) FROM asb_oltp.sales.order_lines
UNION ALL SELECT 'critical', 'invoices: blank or duplicate key', COUNT(*) - COUNT(DISTINCT InvoiceID) FROM asb_oltp.sales.invoices
UNION ALL SELECT 'critical', 'invoice lines: blank or duplicate key', COUNT(*) - COUNT(DISTINCT InvoiceLineID) FROM asb_oltp.sales.invoice_lines
UNION ALL SELECT 'critical', 'customers: blank or duplicate key', COUNT(*) - COUNT(DISTINCT CustomerID) FROM asb_oltp.sales.customers
UNION ALL SELECT 'critical', 'products: blank or duplicate key', COUNT(*) - COUNT(DISTINCT StockItemID) FROM asb_oltp.warehouse.stock_items
UNION ALL SELECT 'critical', 'people: blank or duplicate key', COUNT(*) - COUNT(DISTINCT PersonID) FROM asb_oltp.application.people
UNION ALL SELECT 'critical', 'cities: blank or duplicate key', COUNT(*) - COUNT(DISTINCT CityID) FROM asb_oltp.application.cities
UNION ALL SELECT 'critical', 'orders: more than one invoice', COUNT(*) - COUNT(DISTINCT OrderID) FROM asb_oltp.sales.invoices

-- Links: every row points to a parent that exists. 01_ingest_csv.py checks all the other links.
UNION ALL SELECT 'critical', 'order lines: order not found', COUNT(*) FROM asb_oltp.sales.order_lines AS l ANTI JOIN asb_oltp.sales.orders AS o ON l.OrderID = o.OrderID
UNION ALL SELECT 'critical', 'invoice lines: invoice not found', COUNT(*) FROM asb_oltp.sales.invoice_lines AS l ANTI JOIN asb_oltp.sales.invoices AS i ON l.InvoiceID = i.InvoiceID
UNION ALL SELECT 'critical', 'invoices: order not found', COUNT(*) FROM asb_oltp.sales.invoices AS i ANTI JOIN asb_oltp.sales.orders AS o ON i.OrderID = o.OrderID
UNION ALL SELECT 'critical', 'orders: customer not found', COUNT(*) FROM asb_oltp.sales.orders AS o ANTI JOIN asb_oltp.sales.customers AS c ON o.CustomerID = c.CustomerID

-- Quantities and money
UNION ALL SELECT 'critical', 'order lines: quantity not above 0', COUNT(*) FROM asb_oltp.sales.order_lines WHERE Quantity <= 0
UNION ALL SELECT 'critical', 'order lines: picked below 0 or above ordered', COUNT(*) FROM asb_oltp.sales.order_lines WHERE PickedQuantity NOT BETWEEN 0 AND Quantity
UNION ALL SELECT 'critical', 'order lines: negative price, or tax rate not 0 to 100', COUNT(*) FROM asb_oltp.sales.order_lines WHERE UnitPrice < 0 OR TaxRate NOT BETWEEN 0 AND 100
UNION ALL SELECT 'critical', 'invoice lines: quantity not above 0', COUNT(*) FROM asb_oltp.sales.invoice_lines WHERE Quantity <= 0
UNION ALL SELECT 'critical', 'invoice lines: negative price, or tax rate not 0 to 100', COUNT(*) FROM asb_oltp.sales.invoice_lines WHERE UnitPrice < 0 OR TaxRate NOT BETWEEN 0 AND 100
UNION ALL SELECT 'critical', 'invoice lines: total is not quantity x price + tax', COUNT(*) FROM asb_oltp.sales.invoice_lines WHERE ABS(Quantity * UnitPrice + TaxAmount - ExtendedPrice) > 0.01

-- Dates: valid and in a sensible order
UNION ALL SELECT 'critical', 'orders: dated after the extract', COUNT(*) FROM asb_oltp.sales.orders WHERE OrderDate > (SELECT MAX(extract_date) FROM asb_oltp.etl.load_log)
UNION ALL SELECT 'critical', 'invoices: dated after the extract', COUNT(*) FROM asb_oltp.sales.invoices WHERE InvoiceDate > (SELECT MAX(extract_date) FROM asb_oltp.etl.load_log)
UNION ALL SELECT 'critical', 'orders: before the customer account opened', COUNT(*) FROM asb_oltp.sales.orders AS o INNER JOIN asb_oltp.sales.customers AS c ON o.CustomerID = c.CustomerID WHERE o.OrderDate < c.AccountOpenedDate
UNION ALL SELECT 'critical', 'orders: expected delivery before order', COUNT(*) FROM asb_oltp.sales.orders WHERE ExpectedDeliveryDate < OrderDate
UNION ALL SELECT 'critical', 'invoices: before the order', COUNT(*) FROM asb_oltp.sales.invoices AS i INNER JOIN asb_oltp.sales.orders AS o ON i.OrderID = o.OrderID WHERE i.InvoiceDate < o.OrderDate
UNION ALL SELECT 'critical', 'invoices: delivered before invoiced', COUNT(*) FROM asb_oltp.sales.invoices WHERE CAST(ConfirmedDeliveryTime AS DATE) < InvoiceDate

-- Unusual but possible, so worth a look
UNION ALL SELECT 'warning', 'orders: never invoiced', COUNT(*) FROM asb_oltp.sales.orders AS o ANTI JOIN asb_oltp.sales.invoices AS i ON o.OrderID = i.OrderID
UNION ALL SELECT 'warning', 'invoices: more than 180 days after the order', COUNT(*) FROM asb_oltp.sales.invoices AS i INNER JOIN asb_oltp.sales.orders AS o ON i.OrderID = o.OrderID WHERE i.InvoiceDate - o.OrderDate > 180
UNION ALL SELECT 'warning', 'invoices: delivery not confirmed', COUNT(*) FROM asb_oltp.sales.invoices WHERE ConfirmedDeliveryTime IS NULL
UNION ALL SELECT 'warning', 'invoice lines: sold at a loss', COUNT(*) FROM asb_oltp.sales.invoice_lines WHERE LineProfit < 0;
