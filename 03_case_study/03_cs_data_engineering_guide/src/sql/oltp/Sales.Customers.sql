CREATE TABLE sales.customers (
    CustomerID                  INTEGER PRIMARY KEY
    ,CustomerName               VARCHAR
    ,BillToCustomerID           INTEGER NOT NULL
    ,CustomerCategoryID         INTEGER NOT NULL REFERENCES sales.customer_categories (CustomerCategoryID)
    ,BuyingGroupID              INTEGER REFERENCES sales.buying_groups (BuyingGroupID)
    ,PrimaryContactPersonID     INTEGER NOT NULL
    ,AlternateContactPersonID   INTEGER
    ,DeliveryMethodID           INTEGER NOT NULL
    ,DeliveryCityID             INTEGER NOT NULL
    ,CreditLimit                DECIMAL(18,2)
    ,AccountOpenedDate          DATE NOT NULL
    ,StandardDiscountPercentage DECIMAL(18,3) NOT NULL
    ,IsStatementSent            BOOLEAN NOT NULL
    ,IsOnCreditHold             BOOLEAN NOT NULL
    ,PaymentDays                INTEGER NOT NULL
    ,PhoneNumber                VARCHAR
    ,WebsiteURL                 VARCHAR
    ,DeliveryAddressLine        VARCHAR
    ,DeliveryLocationLat        DOUBLE NOT NULL
    ,DeliveryLocationLong       DOUBLE NOT NULL
);

INSERT INTO sales.customers
SELECT
    CAST(CustomerID AS INTEGER)
    ,CustomerName
    ,CAST(BillToCustomerID AS INTEGER)
    ,CAST(CustomerCategoryID AS INTEGER)
    ,CAST(BuyingGroupID AS INTEGER)
    ,CAST(PrimaryContactPersonID AS INTEGER)
    ,CAST(AlternateContactPersonID AS INTEGER)
    ,CAST(DeliveryMethodID AS INTEGER)
    ,CAST(DeliveryCityID AS INTEGER)
    ,CAST(CreditLimit AS DECIMAL(18,2))
    ,CAST(STRPTIME(AccountOpenedDate, '%d/%m/%Y') AS DATE)
    ,CAST(StandardDiscountPercentage AS DECIMAL(18,3))
    ,CAST(IsStatementSent AS BOOLEAN)
    ,CAST(IsOnCreditHold AS BOOLEAN)
    ,CAST(PaymentDays AS INTEGER)
    ,PhoneNumber
    ,WebsiteURL
    ,DeliveryAddressLine
    ,CAST(REPLACE(DeliveryLocationLat, ',', '.') AS DOUBLE)
    ,CAST(REPLACE(DeliveryLocationLong, ',', '.') AS DOUBLE)
FROM read_csv(
    '{folder_path}/Sales.Customers.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
