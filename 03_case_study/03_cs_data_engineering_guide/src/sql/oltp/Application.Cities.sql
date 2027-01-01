CREATE TABLE application.cities (
    CityID                    INTEGER PRIMARY KEY
    ,CityName                 VARCHAR
    ,StateProvinceID          INTEGER NOT NULL REFERENCES application.state_provinces (StateProvinceID)
    ,Latitude                 DOUBLE NOT NULL
    ,Longitude                DOUBLE NOT NULL
    ,LatestRecordedPopulation BIGINT
);

INSERT INTO application.cities
SELECT
    CAST(CityID AS INTEGER)
    ,CityName
    ,CAST(StateProvinceID AS INTEGER)
    ,CAST(REPLACE(Latitude, ',', '.') AS DOUBLE)
    ,CAST(REPLACE(Longitude, ',', '.') AS DOUBLE)
    ,CAST(LatestRecordedPopulation AS BIGINT)
FROM read_csv(
    '{folder_path}/Application.Cities.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
