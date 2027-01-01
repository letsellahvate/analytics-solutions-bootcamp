CREATE TABLE warehouse.stock_item_holdings (
    StockItemID            INTEGER PRIMARY KEY REFERENCES warehouse.stock_items (StockItemID)
    ,QuantityOnHand        INTEGER NOT NULL
    ,BinLocation           VARCHAR
    ,LastStocktakeQuantity INTEGER NOT NULL
    ,LastCostPrice         DECIMAL(18,2) NOT NULL
    ,ReorderLevel          INTEGER NOT NULL
    ,TargetStockLevel      INTEGER NOT NULL
);

INSERT INTO warehouse.stock_item_holdings
SELECT
    CAST(StockItemID AS INTEGER)
    ,CAST(QuantityOnHand AS INTEGER)
    ,BinLocation
    ,CAST(LastStocktakeQuantity AS INTEGER)
    ,CAST(LastCostPrice AS DECIMAL(18,2))
    ,CAST(ReorderLevel AS INTEGER)
    ,CAST(TargetStockLevel AS INTEGER)
FROM read_csv(
    '{folder_path}/Warehouse.StockItemHoldings.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
