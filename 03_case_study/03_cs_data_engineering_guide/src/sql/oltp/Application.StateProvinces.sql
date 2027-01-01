CREATE TABLE application.state_provinces (
    StateProvinceID           INTEGER PRIMARY KEY
    ,StateProvinceCode        VARCHAR
    ,StateProvinceName        VARCHAR
    ,CountryID                INTEGER NOT NULL REFERENCES application.countries (CountryID)
    ,SalesTerritory           VARCHAR
    ,LatestRecordedPopulation BIGINT NOT NULL
);

INSERT INTO application.state_provinces
SELECT
    CAST(StateProvinceID AS INTEGER)
    ,StateProvinceCode
    ,StateProvinceName
    ,CAST(CountryID AS INTEGER)
    ,SalesTerritory
    ,CAST(LatestRecordedPopulation AS BIGINT)
FROM read_csv(
    '{folder_path}/Application.StateProvinces.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
