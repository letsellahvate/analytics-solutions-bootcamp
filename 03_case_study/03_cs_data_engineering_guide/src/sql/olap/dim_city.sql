-- dim_city: one row per city.
-- SCD Type 1: if a city's details change, the old values are overwritten.

-- 1. Create the table, on the first run only.
--    city_key is the warehouse's own key (surrogate key). Facts will point to it.
--    city_id is the key from the source system (business key).
CREATE SEQUENCE IF NOT EXISTS seq_city_key START 1;

CREATE TABLE IF NOT EXISTS dim_city (
    city_key           INTEGER PRIMARY KEY
    ,city_id           INTEGER NOT NULL UNIQUE
    ,city_name         VARCHAR NOT NULL
    ,state_province    VARCHAR NOT NULL
    ,country           VARCHAR NOT NULL
    ,region            VARCHAR NOT NULL
    ,sales_territory   VARCHAR NOT NULL
    ,latitude          DOUBLE
    ,longitude         DOUBLE
    ,population        BIGINT
);

-- 2. Add an "Unknown" row, so a fact without a matching city still has a row to point to.
INSERT INTO dim_city
VALUES (-1, -1, 'Unknown', 'Unknown', 'Unknown', 'Unknown', 'Unknown', NULL, NULL, NULL)
ON CONFLICT DO NOTHING;

-- 3. Staging: join the three source tables into one row per city.
CREATE OR REPLACE TEMP TABLE stg_city AS
SELECT
    c.CityID                     AS city_id
    ,c.CityName                  AS city_name
    ,s.StateProvinceName         AS state_province
    ,n.CountryName               AS country
    ,n.Region                    AS region
    ,s.SalesTerritory            AS sales_territory
    ,c.Latitude                  AS latitude
    ,c.Longitude                 AS longitude
    ,c.LatestRecordedPopulation  AS population
FROM asb_oltp.application.cities AS c
LEFT JOIN asb_oltp.application.state_provinces AS s
    ON c.StateProvinceID = s.StateProvinceID
LEFT JOIN asb_oltp.application.countries AS n
    ON s.CountryID = n.CountryID;

-- 4. Update cities we already have, but only where something changed.
--    IS DISTINCT FROM works like <>, but also compares blanks correctly.
UPDATE dim_city AS d
SET
    city_name        = s.city_name
    ,state_province  = s.state_province
    ,country         = s.country
    ,region          = s.region
    ,sales_territory = s.sales_territory
    ,latitude        = s.latitude
    ,longitude       = s.longitude
    ,population      = s.population
FROM stg_city AS s
WHERE d.city_id = s.city_id
    AND (
        d.city_name          IS DISTINCT FROM s.city_name
        OR d.state_province  IS DISTINCT FROM s.state_province
        OR d.country         IS DISTINCT FROM s.country
        OR d.region          IS DISTINCT FROM s.region
        OR d.sales_territory IS DISTINCT FROM s.sales_territory
        OR d.latitude        IS DISTINCT FROM s.latitude
        OR d.longitude       IS DISTINCT FROM s.longitude
        OR d.population      IS DISTINCT FROM s.population
    );

-- 5. Insert cities we do not have yet. ANTI JOIN keeps only rows with no match.
INSERT INTO dim_city
SELECT
    NEXTVAL('seq_city_key')
    ,s.city_id
    ,s.city_name
    ,s.state_province
    ,s.country
    ,s.region
    ,s.sales_territory
    ,s.latitude
    ,s.longitude
    ,s.population
FROM stg_city AS s
ANTI JOIN dim_city AS d
    ON s.city_id = d.city_id;
