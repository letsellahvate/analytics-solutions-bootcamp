-- dim_stock_item: one row per product.
-- SCD Type 1: if a product's details change, the old values are overwritten.
-- Price changes do not affect past sales, because the facts store the price charged.
-- Product groups are in bridge_stock_item_group, as a product can have several.

-- 1. Create the table, on the first run only.
CREATE SEQUENCE IF NOT EXISTS seq_stock_item_key START 1;

CREATE TABLE IF NOT EXISTS dim_stock_item (
    stock_item_key            INTEGER PRIMARY KEY
    ,stock_item_id            INTEGER NOT NULL UNIQUE
    ,stock_item_name          VARCHAR NOT NULL
    ,supplier_name            VARCHAR NOT NULL
    ,color                    VARCHAR NOT NULL
    ,brand                    VARCHAR NOT NULL
    ,size                     VARCHAR NOT NULL
    ,unit_package             VARCHAR NOT NULL
    ,outer_package            VARCHAR NOT NULL
    ,quantity_per_outer       INTEGER
    ,lead_time_days           INTEGER
    ,is_chiller_stock         BOOLEAN
    ,tax_rate                 DECIMAL(18,3)
    ,unit_price               DECIMAL(18,2)
    ,recommended_retail_price DECIMAL(18,2)
    ,weight_per_unit          DECIMAL(18,3)
);

-- 2. Add an "Unknown" row.
INSERT INTO dim_stock_item
VALUES (
    -1, -1, 'Unknown', 'Unknown', 'Unknown', 'Unknown', 'Unknown', 'Unknown', 'Unknown'
    ,NULL, NULL, NULL, NULL, NULL, NULL, NULL
)
ON CONFLICT DO NOTHING;

-- 3. Staging: look up the supplier, color and package names.
--    Package types are joined twice: once for the unit, once for the outer package.
--    Most products have no brand and many have no color or size, so those show 'N/A'.
CREATE OR REPLACE TEMP TABLE stg_stock_item AS
SELECT
    i.StockItemID                     AS stock_item_id
    ,i.StockItemName                  AS stock_item_name
    ,p.SupplierName                   AS supplier_name
    ,COALESCE(c.ColorName, 'N/A')     AS color
    ,COALESCE(i.Brand, 'N/A')         AS brand
    ,COALESCE(i.Size, 'N/A')          AS size
    ,u.PackageTypeName                AS unit_package
    ,o.PackageTypeName                AS outer_package
    ,i.QuantityPerOuter               AS quantity_per_outer
    ,i.LeadTimeDays                   AS lead_time_days
    ,i.IsChillerStock                 AS is_chiller_stock
    ,i.TaxRate                        AS tax_rate
    ,i.UnitPrice                      AS unit_price
    ,i.RecommendedRetailPrice         AS recommended_retail_price
    ,i.TypicalWeightPerUnit           AS weight_per_unit
FROM asb_oltp.warehouse.stock_items AS i
LEFT JOIN asb_oltp.purchasing.suppliers AS p
    ON i.SupplierID = p.SupplierID
LEFT JOIN asb_oltp.warehouse.colors AS c
    ON i.ColorID = c.ColorID
LEFT JOIN asb_oltp.warehouse.package_types AS u
    ON i.UnitPackageID = u.PackageTypeID
LEFT JOIN asb_oltp.warehouse.package_types AS o
    ON i.OuterPackageID = o.PackageTypeID;

-- 4. Update products we already have, but only where something changed.
UPDATE dim_stock_item AS d
SET
    stock_item_name           = s.stock_item_name
    ,supplier_name            = s.supplier_name
    ,color                    = s.color
    ,brand                    = s.brand
    ,size                     = s.size
    ,unit_package             = s.unit_package
    ,outer_package            = s.outer_package
    ,quantity_per_outer       = s.quantity_per_outer
    ,lead_time_days           = s.lead_time_days
    ,is_chiller_stock         = s.is_chiller_stock
    ,tax_rate                 = s.tax_rate
    ,unit_price               = s.unit_price
    ,recommended_retail_price = s.recommended_retail_price
    ,weight_per_unit          = s.weight_per_unit
FROM stg_stock_item AS s
WHERE d.stock_item_id = s.stock_item_id
    AND (
        d.stock_item_name              IS DISTINCT FROM s.stock_item_name
        OR d.supplier_name             IS DISTINCT FROM s.supplier_name
        OR d.color                     IS DISTINCT FROM s.color
        OR d.brand                     IS DISTINCT FROM s.brand
        OR d.size                      IS DISTINCT FROM s.size
        OR d.unit_package              IS DISTINCT FROM s.unit_package
        OR d.outer_package             IS DISTINCT FROM s.outer_package
        OR d.quantity_per_outer        IS DISTINCT FROM s.quantity_per_outer
        OR d.lead_time_days            IS DISTINCT FROM s.lead_time_days
        OR d.is_chiller_stock          IS DISTINCT FROM s.is_chiller_stock
        OR d.tax_rate                  IS DISTINCT FROM s.tax_rate
        OR d.unit_price                IS DISTINCT FROM s.unit_price
        OR d.recommended_retail_price  IS DISTINCT FROM s.recommended_retail_price
        OR d.weight_per_unit           IS DISTINCT FROM s.weight_per_unit
    );

-- 5. Insert products we do not have yet.
INSERT INTO dim_stock_item
SELECT
    NEXTVAL('seq_stock_item_key')
    ,s.stock_item_id
    ,s.stock_item_name
    ,s.supplier_name
    ,s.color
    ,s.brand
    ,s.size
    ,s.unit_package
    ,s.outer_package
    ,s.quantity_per_outer
    ,s.lead_time_days
    ,s.is_chiller_stock
    ,s.tax_rate
    ,s.unit_price
    ,s.recommended_retail_price
    ,s.weight_per_unit
FROM stg_stock_item AS s
ANTI JOIN dim_stock_item AS d
    ON s.stock_item_id = d.stock_item_id;
