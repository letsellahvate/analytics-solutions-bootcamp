CREATE TABLE application.transaction_types (
    TransactionTypeID    INTEGER PRIMARY KEY
    ,TransactionTypeName VARCHAR
);

INSERT INTO application.transaction_types
SELECT
    CAST(TransactionTypeID AS INTEGER)
    ,TransactionTypeName
FROM read_csv(
    '{folder_path}/Application.TransactionTypes.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
