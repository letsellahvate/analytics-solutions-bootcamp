-- One row per calendar day. WWI's financial year starts on 1 November and is named
-- after the year it ends in, so 1 November 2013 is the first day of fiscal year 2014.
CREATE TABLE IF NOT EXISTS dim_date (
    date_key         INTEGER PRIMARY KEY
    ,full_date       DATE NOT NULL UNIQUE
    ,year            INTEGER NOT NULL
    ,quarter         INTEGER NOT NULL
    ,month           INTEGER NOT NULL
    ,day_of_month    INTEGER NOT NULL
    ,day_of_week     INTEGER NOT NULL
    ,day_name        VARCHAR NOT NULL
    ,month_name      VARCHAR NOT NULL
    ,year_month      VARCHAR NOT NULL
    ,is_weekend      BOOLEAN NOT NULL
    ,fiscal_year     INTEGER NOT NULL
    ,fiscal_quarter  INTEGER NOT NULL
    ,fiscal_month    INTEGER NOT NULL
);

INSERT INTO dim_date
SELECT
    CAST(STRFTIME(datum, '%Y%m%d') AS INTEGER) AS date_key
    ,CAST(datum AS DATE) AS full_date
    ,YEAR(datum) AS year
    ,QUARTER(datum) AS quarter
    ,MONTH(datum) AS month
    ,DAY(datum) AS day_of_month
    -- DuckDB: Sunday = 0 and Saturday = 6
    ,DAYOFWEEK(datum) AS day_of_week
    ,STRFTIME(datum, '%A') AS day_name
    ,STRFTIME(datum, '%B') AS month_name
    ,STRFTIME(datum, '%Y-%m') AS year_month
    ,DAYOFWEEK(datum) IN (0, 6) AS is_weekend
    -- Moving the date forward two months turns November into month 1 of the next year
    ,YEAR(datum + INTERVAL 2 MONTH) AS fiscal_year
    ,QUARTER(datum + INTERVAL 2 MONTH) AS fiscal_quarter
    ,MONTH(datum + INTERVAL 2 MONTH) AS fiscal_month
FROM GENERATE_SERIES(
    DATE '2013-01-01'
    ,DATE '2030-12-31'
    ,INTERVAL '1 day'
) AS generated_dates(datum)
ON CONFLICT (date_key) DO NOTHING;
