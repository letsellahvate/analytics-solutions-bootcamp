CREATE TABLE sales.customer_categories (
    CustomerCategoryID    INTEGER PRIMARY KEY
    ,CustomerCategoryName VARCHAR
);

INSERT INTO sales.customer_categories
SELECT
    CAST(CustomerCategoryID AS INTEGER)
    ,CustomerCategoryName
FROM read_csv(
    '{folder_path}/Sales.CustomerCategories.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
