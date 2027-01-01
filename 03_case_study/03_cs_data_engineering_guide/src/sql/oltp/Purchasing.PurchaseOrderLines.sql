CREATE TABLE purchasing.purchase_order_lines (
    PurchaseOrderLineID        INTEGER PRIMARY KEY
    ,PurchaseOrderID           INTEGER NOT NULL REFERENCES purchasing.purchase_orders (PurchaseOrderID)
    ,StockItemID               INTEGER NOT NULL
    ,OrderedOuters             INTEGER NOT NULL
    ,Description               VARCHAR
    ,ReceivedOuters            INTEGER NOT NULL
    ,PackageTypeID             INTEGER NOT NULL
    ,ExpectedUnitPricePerOuter DECIMAL(18,2) NOT NULL
    ,LastReceiptDate           DATE
    ,IsOrderLineFinalized      BOOLEAN NOT NULL
);

INSERT INTO purchasing.purchase_order_lines
SELECT
    CAST(PurchaseOrderLineID AS INTEGER)
    ,CAST(PurchaseOrderID AS INTEGER)
    ,CAST(StockItemID AS INTEGER)
    ,CAST(OrderedOuters AS INTEGER)
    ,Description
    ,CAST(ReceivedOuters AS INTEGER)
    ,CAST(PackageTypeID AS INTEGER)
    ,CAST(ExpectedUnitPricePerOuter AS DECIMAL(18,2))
    ,CAST(LastReceiptDate AS DATE)
    ,CAST(IsOrderLineFinalized AS BOOLEAN)
FROM read_csv(
    '{folder_path}/Purchasing.PurchaseOrderLines.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
