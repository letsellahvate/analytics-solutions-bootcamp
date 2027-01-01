CREATE TABLE sales.buying_groups (
    BuyingGroupID    INTEGER PRIMARY KEY
    ,BuyingGroupName VARCHAR
);

INSERT INTO sales.buying_groups
SELECT
    CAST(BuyingGroupID AS INTEGER)
    ,BuyingGroupName
FROM read_csv(
    '{folder_path}/Sales.BuyingGroups.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
