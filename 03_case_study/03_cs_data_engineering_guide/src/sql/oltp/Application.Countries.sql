CREATE TABLE application.countries (
    CountryID                 INTEGER PRIMARY KEY
    ,CountryName              VARCHAR
    ,FormalName               VARCHAR
    ,LatestRecordedPopulation BIGINT NOT NULL
    ,Continent                VARCHAR
    ,Region                   VARCHAR
    ,Subregion                VARCHAR
);

INSERT INTO application.countries
SELECT
    CAST(CountryID AS INTEGER)
    ,CountryName
    ,FormalName
    ,CAST(LatestRecordedPopulation AS BIGINT)
    ,Continent
    ,Region
    ,Subregion
FROM read_csv(
    '{folder_path}/Application.Countries.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
