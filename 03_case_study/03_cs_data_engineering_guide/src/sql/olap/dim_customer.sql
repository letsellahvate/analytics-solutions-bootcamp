-- dim_customer: one row per VERSION of a customer.
-- SCD Type 2 (a change adds a new version): customer_category, buying_group, credit_limit.
-- SCD Type 1 (a change overwrites the old value): everything else.

-- 1. Create the table, on the first run only.
--    customer_id repeats when a customer has several versions. customer_key never does.
--    Each version is valid from effective_from to effective_to, including both days.
CREATE SEQUENCE IF NOT EXISTS seq_customer_key START 1;

CREATE TABLE IF NOT EXISTS dim_customer (
    customer_key             INTEGER PRIMARY KEY
    ,customer_id             INTEGER NOT NULL
    ,customer_name           VARCHAR NOT NULL
    ,bill_to_customer        VARCHAR NOT NULL
    ,customer_category       VARCHAR NOT NULL
    ,buying_group            VARCHAR NOT NULL
    ,credit_limit            DECIMAL(18,2)
    ,delivery_city           VARCHAR NOT NULL
    ,delivery_state_province VARCHAR NOT NULL
    ,account_opened_date     DATE
    ,payment_days            INTEGER
    ,is_on_credit_hold       BOOLEAN
    ,phone_number            VARCHAR
    ,website_url             VARCHAR
    ,effective_from          DATE NOT NULL
    ,effective_to            DATE NOT NULL
    ,is_current              BOOLEAN NOT NULL
    ,UNIQUE (customer_id, effective_from)
);

-- 2. Add an "Unknown" row, valid for all dates.
INSERT INTO dim_customer
VALUES (
    -1, -1, 'Unknown', 'Unknown', 'Unknown', 'Unknown', NULL, 'Unknown', 'Unknown'
    ,NULL, NULL, NULL, NULL, NULL, DATE '1900-01-01', DATE '9999-12-31', TRUE
)
ON CONFLICT DO NOTHING;

-- 3. Staging: one row per customer, as they are in this extract.
--    extract_date is the day the source system produced the files.
CREATE OR REPLACE TEMP TABLE stg_customer AS
SELECT
    c.CustomerID                         AS customer_id
    ,c.CustomerName                      AS customer_name
    ,b.CustomerName                      AS bill_to_customer
    ,g.CustomerCategoryName              AS customer_category
    ,COALESCE(y.BuyingGroupName, 'N/A')  AS buying_group
    ,c.CreditLimit                       AS credit_limit
    ,t.CityName                          AS delivery_city
    ,s.StateProvinceName                 AS delivery_state_province
    ,c.AccountOpenedDate                 AS account_opened_date
    ,c.PaymentDays                       AS payment_days
    ,c.IsOnCreditHold                    AS is_on_credit_hold
    ,c.PhoneNumber                       AS phone_number
    ,c.WebsiteURL                        AS website_url
    ,(SELECT MAX(extract_date) FROM asb_oltp.etl.load_log) AS extract_date
FROM asb_oltp.sales.customers AS c
LEFT JOIN asb_oltp.sales.customers AS b
    ON c.BillToCustomerID = b.CustomerID
LEFT JOIN asb_oltp.sales.customer_categories AS g
    ON c.CustomerCategoryID = g.CustomerCategoryID
LEFT JOIN asb_oltp.sales.buying_groups AS y
    ON c.BuyingGroupID = y.BuyingGroupID
LEFT JOIN asb_oltp.application.cities AS t
    ON c.DeliveryCityID = t.CityID
LEFT JOIN asb_oltp.application.state_provinces AS s
    ON t.StateProvinceID = s.StateProvinceID;

-- 4. Type 1: overwrite these columns in every version of the customer.
UPDATE dim_customer AS d
SET
    customer_name            = s.customer_name
    ,bill_to_customer        = s.bill_to_customer
    ,delivery_city           = s.delivery_city
    ,delivery_state_province = s.delivery_state_province
    ,account_opened_date     = s.account_opened_date
    ,payment_days            = s.payment_days
    ,is_on_credit_hold       = s.is_on_credit_hold
    ,phone_number            = s.phone_number
    ,website_url             = s.website_url
FROM stg_customer AS s
WHERE d.customer_id = s.customer_id
    AND (
        d.customer_name              IS DISTINCT FROM s.customer_name
        OR d.bill_to_customer        IS DISTINCT FROM s.bill_to_customer
        OR d.delivery_city           IS DISTINCT FROM s.delivery_city
        OR d.delivery_state_province IS DISTINCT FROM s.delivery_state_province
        OR d.account_opened_date     IS DISTINCT FROM s.account_opened_date
        OR d.payment_days            IS DISTINCT FROM s.payment_days
        OR d.is_on_credit_hold       IS DISTINCT FROM s.is_on_credit_hold
        OR d.phone_number            IS DISTINCT FROM s.phone_number
        OR d.website_url             IS DISTINCT FROM s.website_url
    );

-- 5. Type 2: find customers whose tracked columns differ from their current version.
CREATE OR REPLACE TEMP TABLE chg_customer AS
SELECT
    d.customer_key
    ,d.effective_from
    ,s.*
FROM dim_customer AS d
INNER JOIN stg_customer AS s
    ON d.customer_id = s.customer_id
WHERE d.is_current
    AND (
        d.customer_category IS DISTINCT FROM s.customer_category
        OR d.buying_group   IS DISTINCT FROM s.buying_group
        OR d.credit_limit   IS DISTINCT FROM s.credit_limit
    );

-- 5a. If the current version started on the extract date itself, this is a corrected file
--     for the same day, so fix that version instead of adding another one.
UPDATE dim_customer AS d
SET
    customer_category = c.customer_category
    ,buying_group     = c.buying_group
    ,credit_limit     = c.credit_limit
FROM chg_customer AS c
WHERE d.customer_key = c.customer_key
    AND c.effective_from >= c.extract_date;

-- 5b. Otherwise close the current version. Its last valid day is the day before the extract.
UPDATE dim_customer AS d
SET
    effective_to = c.extract_date - 1
    ,is_current  = FALSE
FROM chg_customer AS c
WHERE d.customer_key = c.customer_key
    AND c.effective_from < c.extract_date;

-- 6. Insert a row for every customer without a current version. That is either a customer
--    we just closed, valid from the extract date, or a new one, valid from account opening.
INSERT INTO dim_customer
SELECT
    NEXTVAL('seq_customer_key')
    ,s.customer_id
    ,s.customer_name
    ,s.bill_to_customer
    ,s.customer_category
    ,s.buying_group
    ,s.credit_limit
    ,s.delivery_city
    ,s.delivery_state_province
    ,s.account_opened_date
    ,s.payment_days
    ,s.is_on_credit_hold
    ,s.phone_number
    ,s.website_url
    ,CASE
        WHEN s.customer_id IN (SELECT customer_id FROM dim_customer) THEN s.extract_date
        ELSE s.account_opened_date
    END
    ,DATE '9999-12-31'
    ,TRUE
FROM stg_customer AS s
ANTI JOIN dim_customer AS d
    ON s.customer_id = d.customer_id
    AND d.is_current;
