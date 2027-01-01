CREATE TABLE warehouse.stock_item_transactions (
    StockItemTransactionID   INTEGER PRIMARY KEY
    ,StockItemID             INTEGER NOT NULL REFERENCES warehouse.stock_items (StockItemID)
    ,TransactionTypeID       INTEGER NOT NULL
    ,CustomerID              INTEGER
    ,InvoiceID               INTEGER
    ,SupplierID              INTEGER
    ,PurchaseOrderID         INTEGER
    ,TransactionOccurredWhen TIMESTAMP NOT NULL
    ,Quantity                DECIMAL(18,3) NOT NULL
);

INSERT INTO warehouse.stock_item_transactions
SELECT
    CAST(StockItemTransactionID AS INTEGER)
    ,CAST(StockItemID AS INTEGER)
    ,CAST(TransactionTypeID AS INTEGER)
    ,CAST(CustomerID AS INTEGER)
    ,CAST(InvoiceID AS INTEGER)
    ,CAST(SupplierID AS INTEGER)
    ,CAST(PurchaseOrderID AS INTEGER)
    ,CAST(TransactionOccurredWhen AS TIMESTAMP)
    ,CAST(Quantity AS DECIMAL(18,3))
FROM read_csv(
    '{folder_path}/Warehouse.StockItemTransactions.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
