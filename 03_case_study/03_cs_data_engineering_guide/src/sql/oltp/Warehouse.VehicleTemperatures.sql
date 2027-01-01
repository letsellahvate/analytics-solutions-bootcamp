CREATE TABLE warehouse.vehicle_temperatures (
    VehicleTemperatureID  INTEGER PRIMARY KEY
    ,VehicleRegistration  VARCHAR
    ,ChillerSensorNumber  INTEGER NOT NULL
    ,RecordedWhen         TIMESTAMP NOT NULL
    ,Temperature          DECIMAL(18,2) NOT NULL
    ,FullSensorData       VARCHAR
);

INSERT INTO warehouse.vehicle_temperatures
SELECT
    CAST(VehicleTemperatureID AS INTEGER)
    ,VehicleRegistration
    ,CAST(ChillerSensorNumber AS INTEGER)
    ,CAST(RecordedWhen AS TIMESTAMP)
    ,CAST(Temperature AS DECIMAL(18,2))
    ,FullSensorData
FROM read_csv(
    '{folder_path}/Warehouse.VehicleTemperatures.csv'
    ,header = true
    ,delim = ';'
    ,quote = '"'
    ,escape = '"'
    ,all_varchar = true
    ,nullstr = ['NULL', '']
);
