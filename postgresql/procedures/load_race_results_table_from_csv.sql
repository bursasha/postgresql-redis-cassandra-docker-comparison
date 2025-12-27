/*
Procedure to load data from a CSV file into the "Race_Results" table.

This PL/pgSQL procedure loads data from a specified CSV file into the "Race_Results" table.
It uses a temporary staging table to buffer the raw CSV data and then resolves textual
track and driver names to their corresponding IDs in "Races" and "Drivers".

CSV format (race_results.csv):
    track,driver,start_position,finish_position,score,was_race_record

Parameters:
    - race_results_csv_path: absolute path to the CSV file containing the race results' data.

Workflow:
    1. Create a temporary table "Tmp_Race_Results" with columns matching the CSV file.
    2. Use COPY to load data from CSV into "Tmp_Race_Results".
    3. For each row in "Tmp_Race_Results" resolve race_id from Races.track,
       driver_id from Drivers.name, and insert a row into "Race_Results".
    4. Drop the temporary table.
    5. Print a NOTICE on success.
*/

CREATE OR REPLACE PROCEDURE load_race_results_table_from_csv(race_results_csv_path TEXT)
LANGUAGE plpgsql
AS $$

DECLARE
    tmp_record RECORD;
    tmp_race_id INTEGER;
    tmp_driver_id INTEGER;

BEGIN
    -- Create a temporary table to load raw CSV data
    CREATE TEMP TABLE Tmp_Race_Results (
        track VARCHAR(40),
        driver VARCHAR(20),
        start_position INTEGER,
        finish_position INTEGER,
        score INTEGER,
        was_race_record BOOLEAN
    );

    BEGIN
        -- Load data from CSV into temporary table
        EXECUTE format(
            'COPY Tmp_Race_Results ('
            || ' track, driver, start_position, finish_position, score, was_race_record'
            || ' ) FROM %L WITH (FORMAT csv, HEADER true)',
            race_results_csv_path
        );

        -- Process staging rows and insert into "Race_Results"
        FOR tmp_record IN (SELECT * FROM Tmp_Race_Results) LOOP
            -- Resolve race_id from "Races" table by track name
            SELECT id INTO tmp_race_id FROM Races WHERE track = tmp_record.track;

            -- Resolve driver_id from "Drivers" table by driver name
            SELECT id INTO tmp_driver_id FROM Drivers WHERE name = tmp_record.driver;

            -- Insert into "Race_Results" with FK IDs
            INSERT INTO Race_Results (race_id, driver_id, start_position, finish_position, score, was_race_record)
                VALUES (
                    tmp_race_id,
                    tmp_driver_id,
                    tmp_record.start_position,
                    tmp_record.finish_position,
                    tmp_record.score,
                    tmp_record.was_race_record
                );
        END LOOP;

    -- Cleanup temp table and rethrow an informative error
    EXCEPTION
        WHEN OTHERS THEN
            DROP TABLE IF EXISTS Tmp_Race_Results;
            RAISE EXCEPTION 'Error occurred while loading "Race_Results" table from CSV file "%": %.',
                race_results_csv_path, SQLERRM;

    END;

    -- Cleanup temp table
    DROP TABLE IF EXISTS Tmp_Race_Results;

    -- Output success message
    RAISE NOTICE 'Table "Race_Results" successfully loaded from CSV file "%"!', race_results_csv_path;
END;
$$;
