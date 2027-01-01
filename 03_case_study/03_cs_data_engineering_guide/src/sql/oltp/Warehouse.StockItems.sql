CREATE TABLE warehouse.stock_items (
    StockItemID             INTEGER PRIMARY KEY
    ,StockItemName          VARCHAR
    ,SupplierID             INTEGER NOT NULL
    ,ColorID                INTEGER REFERENCES warehouse.colors (ColorID)
    ,UnitPackageID          INTEGER NOT NULL REFERENCES warehouse.package_types (PackageTypeID)
    ,OuterPackageID         INTEGER NOT NULL REFERENCES warehouse.package_types (PackageTypeID)
    ,Brand                  VARCHAR
    ,Size                   VARCHAR
    ,LeadTimeDays           INTEGER NOT NULL
    ,QuantityPerOuter       INTEGER NOT NULL
    ,IsChillerStock         BOOLEAN NOT NULL
    ,Barcode                VARCHAR
    ,TaxRate                DECIMAL(18,3) NOT NULL
    ,UnitPrice              DECIMAL(18,2) NOT NULL
    ,RecommendedRetailPrice DECIMAL(18,2) NOT NULL
    ,TypicalWeightPerUnit   DECIMAL(18,3) NOT NULL
);

INSERT INTO warehouse.stock_items
SELECT
    CAST(StockItemID AS INTEGER)
    ,StockItemName
    ,CAST(SupplierID AS INTEGER)
    ,CAST(ColorID AS INTEGER)
    ,CAST(UnitPackageID AS INTEGER)
    ,CAST(OuterPackageID AS INTEGER)
    ,Brand
    ,Size
    ,CAST(LeadTimeDays AS INTEGER)
    ,CAST(QuantityPerOuter AS INTEGER)
    ,CAST(IsChillerStock AS BOOLEAN)
    ,Barcode
    ,CAST(TaxRate AS DECIMAL(18,3))
    ,CAST(UnitPrice AS DECIMAL(18,2))
    ,CAST(RecommendedRetailPrice AS DECIMAL(18,2))
    ,CAST(TypicalWeightPerUnit AS DECIMAL(18,3))
FROM read_csv(
    '{folder_path}/Warehouse.StockItems.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
