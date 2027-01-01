CREATE TABLE purchasing.purchase_orders (
    PurchaseOrderID       INTEGER PRIMARY KEY
    ,SupplierID           INTEGER NOT NULL REFERENCES purchasing.suppliers (SupplierID)
    ,OrderDate            DATE NOT NULL
    ,DeliveryMethodID     INTEGER NOT NULL
    ,ContactPersonID      INTEGER NOT NULL
    ,ExpectedDeliveryDate DATE NOT NULL
    ,SupplierReference    VARCHAR
    ,IsOrderFinalized     BOOLEAN NOT NULL
);

INSERT INTO purchasing.purchase_orders
SELECT
    CAST(PurchaseOrderID AS INTEGER)
    ,CAST(SupplierID AS INTEGER)
    ,CAST(OrderDate AS DATE)
    ,CAST(DeliveryMethodID AS INTEGER)
    ,CAST(ContactPersonID AS INTEGER)
    ,CAST(ExpectedDeliveryDate AS DATE)
    ,SupplierReference
    ,CAST(IsOrderFinalized AS BOOLEAN)
FROM read_csv(
    '{folder_path}/Purchasing.PurchaseOrders.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
