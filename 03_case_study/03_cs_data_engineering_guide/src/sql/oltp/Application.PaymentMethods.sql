CREATE TABLE application.payment_methods (
    PaymentMethodID    INTEGER PRIMARY KEY
    ,PaymentMethodName VARCHAR
);

INSERT INTO application.payment_methods
SELECT
    CAST(PaymentMethodID AS INTEGER)
    ,PaymentMethodName
FROM read_csv(
    '{folder_path}/Application.PaymentMethods.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
