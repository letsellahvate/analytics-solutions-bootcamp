CREATE TABLE warehouse.cold_room_temperatures (
    ColdRoomTemperatureID  INTEGER PRIMARY KEY
    ,ColdRoomSensorNumber  INTEGER NOT NULL
    ,RecordedWhen          TIMESTAMP NOT NULL
    ,Temperature           DECIMAL(18,2) NOT NULL
);

INSERT INTO warehouse.cold_room_temperatures
SELECT
    CAST(ColdRoomTemperatureID AS INTEGER)
    ,CAST(ColdRoomSensorNumber AS INTEGER)
    ,CAST(RecordedWhen AS TIMESTAMP)
    ,CAST(Temperature AS DECIMAL(18,2))
FROM read_csv(
    '{folder_path}/Warehouse.ColdRoomTemperatures.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
