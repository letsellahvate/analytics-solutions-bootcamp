CREATE TABLE purchasing.suppliers (
    SupplierID                INTEGER PRIMARY KEY
    ,SupplierName             VARCHAR
    ,SupplierCategoryID       INTEGER NOT NULL REFERENCES purchasing.supplier_categories (SupplierCategoryID)
    ,PrimaryContactPersonID   INTEGER NOT NULL
    ,AlternateContactPersonID INTEGER NOT NULL
    ,DeliveryMethodID         INTEGER
    ,DeliveryCityID           INTEGER NOT NULL
    ,PostalCityID             INTEGER NOT NULL
    ,SupplierReference        VARCHAR
    ,PaymentDays              INTEGER NOT NULL
    ,PhoneNumber              VARCHAR
    ,WebsiteURL               VARCHAR
    ,DeliveryAddressLine      VARCHAR
    ,DeliveryLocationLat      DOUBLE NOT NULL
    ,DeliveryLocationLong     DOUBLE NOT NULL
);

INSERT INTO purchasing.suppliers
SELECT
    CAST(SupplierID AS INTEGER)
    ,SupplierName
    ,CAST(SupplierCategoryID AS INTEGER)
    ,CAST(PrimaryContactPersonID AS INTEGER)
    ,CAST(AlternateContactPersonID AS INTEGER)
    ,CAST(DeliveryMethodID AS INTEGER)
    ,CAST(DeliveryCityID AS INTEGER)
    ,CAST(PostalCityID AS INTEGER)
    ,SupplierReference
    ,CAST(PaymentDays AS INTEGER)
    ,PhoneNumber
    ,WebsiteURL
    ,DeliveryAddressLine
    ,CAST(REPLACE(DeliveryLocationLat, ',', '.') AS DOUBLE)
    ,CAST(REPLACE(DeliveryLocationLong, ',', '.') AS DOUBLE)
FROM read_csv(
    '{folder_path}/Purchasing.Suppliers.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
