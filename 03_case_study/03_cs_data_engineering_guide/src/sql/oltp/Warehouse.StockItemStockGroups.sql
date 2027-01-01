CREATE TABLE warehouse.stock_item_stock_groups (
    StockItemStockGroupID  INTEGER PRIMARY KEY
    ,StockItemID           INTEGER NOT NULL REFERENCES warehouse.stock_items (StockItemID)
    ,StockGroupID          INTEGER NOT NULL REFERENCES warehouse.stock_groups (StockGroupID)
);

INSERT INTO warehouse.stock_item_stock_groups
SELECT
    CAST(StockItemStockGroupID AS INTEGER)
    ,CAST(StockItemID AS INTEGER)
    ,CAST(StockGroupID AS INTEGER)
FROM read_csv(
    '{folder_path}/Warehouse.StockItemStockGroups.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
