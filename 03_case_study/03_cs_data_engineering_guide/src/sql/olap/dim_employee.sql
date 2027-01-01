-- dim_employee: one row per employee.
-- SCD Type 1: if an employee's details change, the old values are overwritten.

-- 1. Create the table, on the first run only.
CREATE SEQUENCE IF NOT EXISTS seq_employee_key START 1;

CREATE TABLE IF NOT EXISTS dim_employee (
    employee_key     INTEGER PRIMARY KEY
    ,employee_id     INTEGER NOT NULL UNIQUE
    ,full_name       VARCHAR NOT NULL
    ,preferred_name  VARCHAR NOT NULL
    ,is_salesperson  BOOLEAN
);

-- 2. Add an "Unknown" row, e.g. for orders where no picker was recorded.
INSERT INTO dim_employee
VALUES (-1, -1, 'Unknown', 'Unknown', NULL)
ON CONFLICT DO NOTHING;

-- 3. Staging: the people table also holds customer and supplier contacts,
--    so keep employees only.
CREATE OR REPLACE TEMP TABLE stg_employee AS
SELECT
    PersonID        AS employee_id
    ,FullName       AS full_name
    ,PreferredName  AS preferred_name
    ,IsSalesperson  AS is_salesperson
FROM asb_oltp.application.people
WHERE IsEmployee;

-- 4. Update employees we already have, but only where something changed.
UPDATE dim_employee AS d
SET
    full_name       = s.full_name
    ,preferred_name = s.preferred_name
    ,is_salesperson = s.is_salesperson
FROM stg_employee AS s
WHERE d.employee_id = s.employee_id
    AND (
        d.full_name         IS DISTINCT FROM s.full_name
        OR d.preferred_name IS DISTINCT FROM s.preferred_name
        OR d.is_salesperson IS DISTINCT FROM s.is_salesperson
    );

-- 5. Insert employees we do not have yet.
INSERT INTO dim_employee
SELECT
    NEXTVAL('seq_employee_key')
    ,s.employee_id
    ,s.full_name
    ,s.preferred_name
    ,s.is_salesperson
FROM stg_employee AS s
ANTI JOIN dim_employee AS d
    ON s.employee_id = d.employee_id;
