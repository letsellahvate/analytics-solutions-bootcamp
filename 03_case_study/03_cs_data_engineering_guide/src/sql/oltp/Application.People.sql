CREATE TABLE application.people (
    PersonID       INTEGER PRIMARY KEY
    ,FullName      VARCHAR
    ,PreferredName VARCHAR
    ,SearchName    VARCHAR
    ,IsEmployee    BOOLEAN NOT NULL
    ,IsSalesperson BOOLEAN NOT NULL
);

INSERT INTO application.people
SELECT
    CAST(PersonID AS INTEGER)
    ,FullName
    ,PreferredName
    ,SearchName
    ,CAST(IsEmployee AS BOOLEAN)
    ,CAST(IsSalesperson AS BOOLEAN)
FROM read_csv(
    '{folder_path}/Application.People.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
