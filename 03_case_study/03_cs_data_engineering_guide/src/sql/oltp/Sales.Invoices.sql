CREATE TABLE sales.invoices (
    InvoiceID                    INTEGER PRIMARY KEY
    ,CustomerID                  INTEGER NOT NULL REFERENCES sales.customers (CustomerID)
    ,BillToCustomerID            INTEGER NOT NULL REFERENCES sales.customers (CustomerID)
    ,OrderID                     INTEGER NOT NULL REFERENCES sales.orders (OrderID)
    ,DeliveryMethodID            INTEGER NOT NULL
    ,ContactPersonID             INTEGER NOT NULL
    ,AccountsPersonID            INTEGER NOT NULL
    ,SalespersonPersonID         INTEGER NOT NULL
    ,PackedByPersonID            INTEGER NOT NULL
    ,InvoiceDate                 DATE NOT NULL
    ,CustomerPurchaseOrderNumber VARCHAR
    ,DeliveryInstructions        VARCHAR
    ,TotalDryItems               INTEGER NOT NULL
    ,TotalChillerItems           INTEGER NOT NULL
    ,ConfirmedDeliveryTime       TIMESTAMP
    ,ConfirmedReceivedBy         VARCHAR
);

INSERT INTO sales.invoices
SELECT
    CAST(InvoiceID AS INTEGER)
    ,CAST(CustomerID AS INTEGER)
    ,CAST(BillToCustomerID AS INTEGER)
    ,CAST(OrderID AS INTEGER)
    ,CAST(DeliveryMethodID AS INTEGER)
    ,CAST(ContactPersonID AS INTEGER)
    ,CAST(AccountsPersonID AS INTEGER)
    ,CAST(SalespersonPersonID AS INTEGER)
    ,CAST(PackedByPersonID AS INTEGER)
    ,CAST(STRPTIME(InvoiceDate, '%d/%m/%Y') AS DATE)
    ,CustomerPurchaseOrderNumber
    ,DeliveryInstructions
    ,CAST(TotalDryItems AS INTEGER)
    ,CAST(TotalChillerItems AS INTEGER)
    ,CAST(ConfirmedDeliveryTime AS TIMESTAMP)
    ,ConfirmedReceivedBy
FROM read_csv(
    '{folder_path}/Sales.Invoices.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
