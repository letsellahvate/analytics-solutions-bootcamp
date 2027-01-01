CREATE TABLE warehouse.package_types (
    PackageTypeID    INTEGER PRIMARY KEY
    ,PackageTypeName VARCHAR
);

INSERT INTO warehouse.package_types
SELECT
    CAST(PackageTypeID AS INTEGER)
    ,PackageTypeName
FROM read_csv(
    '{folder_path}/Warehouse.PackageTypes.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
