CREATE TABLE sales.invoice_lines (
    InvoiceLineID  INTEGER PRIMARY KEY
    ,InvoiceID     INTEGER NOT NULL REFERENCES sales.invoices (InvoiceID)
    ,StockItemID   INTEGER NOT NULL
    ,Description   VARCHAR
    ,PackageTypeID INTEGER NOT NULL
    ,Quantity      INTEGER NOT NULL
    ,UnitPrice     DECIMAL(18,2) NOT NULL
    ,TaxRate       DECIMAL(18,3) NOT NULL
    ,TaxAmount     DECIMAL(18,2) NOT NULL
    ,LineProfit    DECIMAL(18,2) NOT NULL
    ,ExtendedPrice DECIMAL(18,2) NOT NULL
);

INSERT INTO sales.invoice_lines
SELECT
    CAST(InvoiceLineID AS INTEGER)
    ,CAST(InvoiceID AS INTEGER)
    ,CAST(StockItemID AS INTEGER)
    ,Description
    ,CAST(PackageTypeID AS INTEGER)
    ,CAST(Quantity AS INTEGER)
    ,CAST(UnitPrice AS DECIMAL(18,2))
    ,CAST(TaxRate AS DECIMAL(18,3))
    ,CAST(TaxAmount AS DECIMAL(18,2))
    ,CAST(LineProfit AS DECIMAL(18,2))
    ,CAST(ExtendedPrice AS DECIMAL(18,2))
FROM read_csv(
    '{folder_path}/Sales.InvoiceLines.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
