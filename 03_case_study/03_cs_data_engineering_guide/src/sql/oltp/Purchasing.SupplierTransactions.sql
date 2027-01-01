CREATE TABLE purchasing.supplier_transactions (
    SupplierTransactionID  INTEGER PRIMARY KEY
    ,SupplierID            INTEGER NOT NULL REFERENCES purchasing.suppliers (SupplierID)
    ,TransactionTypeID     INTEGER NOT NULL
    ,PurchaseOrderID       INTEGER REFERENCES purchasing.purchase_orders (PurchaseOrderID)
    ,PaymentMethodID       INTEGER NOT NULL
    ,SupplierInvoiceNumber VARCHAR
    ,TransactionDate       DATE NOT NULL
    ,AmountExcludingTax    DECIMAL(18,2) NOT NULL
    ,TaxAmount             DECIMAL(18,2) NOT NULL
    ,TransactionAmount     DECIMAL(18,2) NOT NULL
    ,OutstandingBalance    DECIMAL(18,2) NOT NULL
    ,FinalizationDate      DATE
    ,IsFinalized           BOOLEAN NOT NULL
);

INSERT INTO purchasing.supplier_transactions
SELECT
    CAST(SupplierTransactionID AS INTEGER)
    ,CAST(SupplierID AS INTEGER)
    ,CAST(TransactionTypeID AS INTEGER)
    ,CAST(PurchaseOrderID AS INTEGER)
    ,CAST(PaymentMethodID AS INTEGER)
    ,SupplierInvoiceNumber
    ,CAST(TransactionDate AS DATE)
    ,CAST(AmountExcludingTax AS DECIMAL(18,2))
    ,CAST(TaxAmount AS DECIMAL(18,2))
    ,CAST(TransactionAmount AS DECIMAL(18,2))
    ,CAST(OutstandingBalance AS DECIMAL(18,2))
    ,CAST(FinalizationDate AS DATE)
    ,CAST(IsFinalized AS BOOLEAN)
FROM read_csv(
    '{folder_path}/Purchasing.SupplierTransactions.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
