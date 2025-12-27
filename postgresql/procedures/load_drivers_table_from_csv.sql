/*
Procedure to load data from a CSV file into the "Drivers" table.

This PL/pgSQL procedure loads data from a specified CSV file into the "Drivers" table.
It uses a temporary staging table to buffer the raw CSV data and then maps the textual
team name to the corresponding Teams.id (foreign key) before inserting into "Drivers".

CSV format (drivers.csv):
    name,birthdate,height_cm,weight_kg,
    nationality_country,nationality_city,team,championships

Parameters:
    - drivers_csv_path: absolute path to the CSV file containing the drivers' data.

Workflow:
    1. Create a temporary table "Tmp_Drivers" with columns matching the CSV file.
    2. Use COPY to load data from CSV into "Tmp_Drivers".
    3. For each row in "Tmp_Drivers" resolve team_id from Teams.id and insert a new row into "Drivers".
    4. Drop the temporary table.
    5. Print a NOTICE on success.
*/

CREATE OR REPLACE PROCEDURE load_drivers_table_from_csv(drivers_csv_path TEXT)
LANGUAGE plpgsql
AS $$

DECLARE
    tmp_record RECORD;
    tmp_team_id INTEGER;

BEGIN
    -- Create a temporary table to load raw CSV data
    CREATE TEMP TABLE Tmp_Drivers (
        name VARCHAR(20),
        birthdate DATE,
        height_cm INTEGER,
        weight_kg INTEGER,
        nationality_country VARCHAR(20),
        nationality_city VARCHAR(20),
        team VARCHAR(30),
        championships INTEGER
    );

    BEGIN
        -- Load data from CSV into temporary table
        EXECUTE format(
            'COPY Tmp_Drivers ('
            || ' name, birthdate, height_cm, weight_kg, '
            || ' nationality_country, nationality_city, team, championships'
            || ' ) FROM %L WITH (FORMAT csv, HEADER true)',
            drivers_csv_path
        );

        -- Process staging rows and insert into "Drivers"
        FOR tmp_record IN (SELECT * FROM Tmp_Drivers) LOOP
            -- Resolve team_id from "Teams" table by team name
            SELECT id INTO tmp_team_id FROM Teams WHERE name = tmp_record.team;

            -- Insert into "Drivers" with FK team_id
            INSERT INTO Drivers (name, birthdate, height_cm, weight_kg,
                                 nationality_country, nationality_city, team_id, championships)
                VALUES (
                    tmp_record.name,
                    tmp_record.birthdate,
                    tmp_record.height_cm,
                    tmp_record.weight_kg,
                    tmp_record.nationality_country,
                    tmp_record.nationality_city,
                    tmp_team_id,
                    tmp_record.championships
                );
        END LOOP;

    -- Cleanup temp table and rethrow an informative error
    EXCEPTION
        WHEN OTHERS THEN
            DROP TABLE IF EXISTS Tmp_Drivers;
            RAISE EXCEPTION 'Error occurred while loading "Drivers" table from CSV file "%": %.',
                drivers_csv_path, SQLERRM;

    END;

    -- Cleanup temp table
    DROP TABLE IF EXISTS Tmp_Drivers;

    -- Output success message
    RAISE NOTICE 'Table "Drivers" successfully loaded from CSV file "%"!', drivers_csv_path;
END;
$$;
