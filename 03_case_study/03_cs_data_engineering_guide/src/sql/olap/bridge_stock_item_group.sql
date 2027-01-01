-- bridge_stock_item_group: one row per product and group.
-- A product can be in several groups, so its sales count once in EACH of its groups.
-- Use this table only to compare groups. Adding the groups together overstates total sales.

-- 1. Create the table, on the first run only.
CREATE TABLE IF NOT EXISTS bridge_stock_item_group (
    stock_item_key     INTEGER NOT NULL REFERENCES dim_stock_item (stock_item_key)
    ,stock_group_name  VARCHAR NOT NULL
    ,PRIMARY KEY (stock_item_key, stock_group_name)
);

-- 2. Staging: the current groups of every product, plus one for the "Unknown" product.
CREATE OR REPLACE TEMP TABLE stg_stock_item_group AS
SELECT
    d.stock_item_key
    ,g.StockGroupName AS stock_group_name
FROM asb_oltp.warehouse.stock_item_stock_groups AS x
INNER JOIN asb_oltp.warehouse.stock_groups AS g
    ON x.StockGroupID = g.StockGroupID
INNER JOIN dim_stock_item AS d
    ON x.StockItemID = d.stock_item_id
UNION
SELECT -1, 'Unknown';

-- 3. Remove links that no longer exist in the source.
DELETE FROM bridge_stock_item_group AS b
WHERE NOT EXISTS (
    SELECT 1
    FROM stg_stock_item_group AS s
    WHERE s.stock_item_key = b.stock_item_key
        AND s.stock_group_name = b.stock_group_name
);

-- 4. Insert links we do not have yet.
INSERT INTO bridge_stock_item_group
SELECT
    s.stock_item_key
    ,s.stock_group_name
FROM stg_stock_item_group AS s
ANTI JOIN bridge_stock_item_group AS b
    ON s.stock_item_key = b.stock_item_key
    AND s.stock_group_name = b.stock_group_name;
