CREATE TABLE application.delivery_methods (
    DeliveryMethodID    INTEGER PRIMARY KEY
    ,DeliveryMethodName VARCHAR
);

INSERT INTO application.delivery_methods
SELECT
    CAST(DeliveryMethodID AS INTEGER)
    ,DeliveryMethodName
FROM read_csv(
    '{folder_path}/Application.DeliveryMethods.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
