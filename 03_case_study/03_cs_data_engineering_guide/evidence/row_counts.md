# Row counts

After both batches, from the run in `full_run.log`.

## Source database

From `etl.load_log`, compared with the tables.

| CSV file | Rows loaded | Rows in table |
| --- | --- | --- |
| Application.Cities.csv | 37,940 | 37,940 |
| Application.Countries.csv | 190 | 190 |
| Application.DeliveryMethods.csv | 10 | 10 |
| Application.PaymentMethods.csv | 4 | 4 |
| Application.People.csv | 1,111 | 1,111 |
| Application.StateProvinces.csv | 53 | 53 |
| Application.TransactionTypes.csv | 13 | 13 |
| Purchasing.PurchaseOrderLines.csv | 8,367 | 8,367 |
| Purchasing.PurchaseOrders.csv | 2,074 | 2,074 |
| Purchasing.SupplierCategories.csv | 9 | 9 |
| Purchasing.SupplierTransactions.csv | 2,438 | 2,438 |
| Purchasing.Suppliers.csv | 13 | 13 |
| Sales.BuyingGroups.csv | 2 | 2 |
| Sales.CustomerCategories.csv | 8 | 8 |
| Sales.CustomerTransactions.csv | 97,147 | 97,147 |
| Sales.Customers.csv | 663 | 663 |
| Sales.InvoiceLines.csv | 228,273 | 228,273 |
| Sales.Invoices.csv | 70,513 | 70,513 |
| Sales.OrderLines.csv | 231,420 | 231,420 |
| Sales.Orders.csv | 73,598 | 73,598 |
| Warehouse.ColdRoomTemperatures.csv | 4 | 4 |
| Warehouse.Colors.csv | 36 | 36 |
| Warehouse.PackageTypes.csv | 14 | 14 |
| Warehouse.StockGroups.csv | 10 | 10 |
| Warehouse.StockItemHoldings.csv | 227 | 227 |
| Warehouse.StockItemStockGroups.csv | 442 | 442 |
| Warehouse.StockItemTransactions.csv | 236,667 | 236,667 |
| Warehouse.StockItems.csv | 227 | 227 |
| Warehouse.VehicleTemperatures.csv | 65,998 | 65,998 |

## Warehouse

| Table | Rows |
| --- | --- |
| dim_date | 6,574 |
| dim_city | 37,941 |
| dim_customer | 667 |
| dim_employee | 20 |
| dim_stock_item | 228 |
| bridge_stock_item_group | 443 |
| fact_order | 231,420 |
| fact_sale | 228,273 |
