CREATE TABLE warehouse.colors (
    ColorID    INTEGER PRIMARY KEY
    ,ColorName VARCHAR
);

INSERT INTO warehouse.colors
SELECT
    CAST(ColorID AS INTEGER)
    ,ColorName
FROM read_csv(
    '{folder_path}/Warehouse.Colors.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
