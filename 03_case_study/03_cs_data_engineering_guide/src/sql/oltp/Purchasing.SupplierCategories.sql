CREATE TABLE purchasing.supplier_categories (
    SupplierCategoryID    INTEGER PRIMARY KEY
    ,SupplierCategoryName VARCHAR
);

INSERT INTO purchasing.supplier_categories
SELECT
    CAST(SupplierCategoryID AS INTEGER)
    ,SupplierCategoryName
FROM read_csv(
    '{folder_path}/Purchasing.SupplierCategories.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
