CREATE TABLE warehouse.stock_groups (
    StockGroupID    INTEGER PRIMARY KEY
    ,StockGroupName VARCHAR
);

INSERT INTO warehouse.stock_groups
SELECT
    CAST(StockGroupID AS INTEGER)
    ,StockGroupName
FROM read_csv(
    '{folder_path}/Warehouse.StockGroups.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
