CREATE TABLE sales.order_lines (
    OrderLineID           INTEGER PRIMARY KEY
    ,OrderID              INTEGER NOT NULL REFERENCES sales.orders (OrderID)
    ,StockItemID          INTEGER NOT NULL
    ,Description          VARCHAR
    ,PackageTypeID        INTEGER NOT NULL
    ,Quantity             INTEGER NOT NULL
    ,UnitPrice            DECIMAL(18,2) NOT NULL
    ,TaxRate              DECIMAL(18,3) NOT NULL
    ,PickedQuantity       INTEGER NOT NULL
    ,PickingCompletedWhen TIMESTAMP
);

INSERT INTO sales.order_lines
SELECT
    CAST(OrderLineID AS INTEGER)
    ,CAST(OrderID AS INTEGER)
    ,CAST(StockItemID AS INTEGER)
    ,Description
    ,CAST(PackageTypeID AS INTEGER)
    ,CAST(Quantity AS INTEGER)
    ,CAST(UnitPrice AS DECIMAL(18,2))
    ,CAST(TaxRate AS DECIMAL(18,3))
    ,CAST(PickedQuantity AS INTEGER)
    ,CAST(PickingCompletedWhen AS TIMESTAMP)
FROM read_csv(
    '{folder_path}/Sales.OrderLines.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
