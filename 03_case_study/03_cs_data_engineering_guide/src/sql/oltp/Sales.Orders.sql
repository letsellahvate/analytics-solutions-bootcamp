CREATE TABLE sales.orders (
    OrderID                      INTEGER PRIMARY KEY
    ,CustomerID                  INTEGER NOT NULL REFERENCES sales.customers (CustomerID)
    ,SalespersonPersonID         INTEGER NOT NULL
    ,PickedByPersonID            INTEGER
    ,ContactPersonID             INTEGER NOT NULL
    ,BackorderOrderID            INTEGER
    ,OrderDate                   DATE NOT NULL
    ,ExpectedDeliveryDate        DATE NOT NULL
    ,CustomerPurchaseOrderNumber VARCHAR
    ,IsUndersupplyBackordered    BOOLEAN NOT NULL
    ,PickingCompletedWhen        TIMESTAMP
);

INSERT INTO sales.orders
SELECT
    CAST(OrderID AS INTEGER)
    ,CAST(CustomerID AS INTEGER)
    ,CAST(SalespersonPersonID AS INTEGER)
    ,CAST(PickedByPersonID AS INTEGER)
    ,CAST(ContactPersonID AS INTEGER)
    ,CAST(BackorderOrderID AS INTEGER)
    ,CAST(STRPTIME(OrderDate, '%d/%m/%Y') AS DATE)
    ,CAST(STRPTIME(ExpectedDeliveryDate, '%d/%m/%Y') AS DATE)
    ,CustomerPurchaseOrderNumber
    ,CAST(IsUndersupplyBackordered AS BOOLEAN)
    ,CAST(PickingCompletedWhen AS TIMESTAMP)
FROM read_csv(
    '{folder_path}/Sales.Orders.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
