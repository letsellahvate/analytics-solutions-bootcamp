CREATE TABLE sales.customer_transactions (
    CustomerTransactionID  INTEGER PRIMARY KEY
    ,CustomerID            INTEGER NOT NULL REFERENCES sales.customers (CustomerID)
    ,TransactionTypeID     INTEGER NOT NULL
    ,InvoiceID             INTEGER REFERENCES sales.invoices (InvoiceID)
    ,PaymentMethodID       INTEGER
    ,TransactionDate       DATE NOT NULL
    ,AmountExcludingTax    DECIMAL(18,2) NOT NULL
    ,TaxAmount             DECIMAL(18,2) NOT NULL
    ,TransactionAmount     DECIMAL(18,2) NOT NULL
    ,OutstandingBalance    DECIMAL(18,2) NOT NULL
    ,FinalizationDate      DATE
    ,IsFinalized           BOOLEAN NOT NULL
);

INSERT INTO sales.customer_transactions
SELECT
    CAST(CustomerTransactionID AS INTEGER)
    ,CAST(CustomerID AS INTEGER)
    ,CAST(TransactionTypeID AS INTEGER)
    ,CAST(InvoiceID AS INTEGER)
    ,CAST(PaymentMethodID AS INTEGER)
    ,CAST(TransactionDate AS DATE)
    ,CAST(AmountExcludingTax AS DECIMAL(18,2))
    ,CAST(TaxAmount AS DECIMAL(18,2))
    ,CAST(TransactionAmount AS DECIMAL(18,2))
    ,CAST(OutstandingBalance AS DECIMAL(18,2))
    ,CAST(FinalizationDate AS DATE)
    ,CAST(IsFinalized AS BOOLEAN)
FROM read_csv(
    '{folder_path}/Sales.CustomerTransactions.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
