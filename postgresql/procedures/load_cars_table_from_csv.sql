/*
Procedure to load data from a CSV file into the "Cars" table.

This PL/pgSQL procedure loads data from a specified CSV file into the "Cars" table.
It uses a temporary staging table to buffer the raw CSV data and then maps the textual
team name to the corresponding Teams.id (foreign key) before inserting into "Cars".

CSV format (cars.csv):
    name,team,engine,power_w,weight_kg

Parameters:
    - cars_csv_path: absolute path to the CSV file containing the cars' data.

Workflow:
    1. Create a temporary table "Tmp_Cars" with columns matching the CSV file.
    2. Use COPY to load data from CSV into "Tmp_Cars".
    3. For each row in "Tmp_Cars" resolve team_id from Teams.id and insert a row into "Cars".
    4. Drop the temporary table.
    5. Print a NOTICE on success.
*/

CREATE OR REPLACE PROCEDURE load_cars_table_from_csv(cars_csv_path TEXT)
LANGUAGE plpgsql
AS $$

DECLARE
    tmp_record RECORD;
    tmp_team_id INTEGER;

BEGIN
    -- Create a temporary table to load raw CSV data
    CREATE TEMP TABLE Tmp_Cars (
        name VARCHAR(30),
        team VARCHAR(30),
        engine VARCHAR(30),
        power_w INTEGER,
        weight_kg INTEGER
    );

    BEGIN
        -- Load data from CSV into temporary table
        EXECUTE format(
            'COPY Tmp_Cars ('
            || ' name, team, engine, power_w, weight_kg'
            || ' ) FROM %L WITH (FORMAT csv, HEADER true)',
            cars_csv_path
        );

        -- Process staging rows and insert into "Cars"
        FOR tmp_record IN (SELECT * FROM Tmp_Cars) LOOP
            -- Resolve team_id from "Teams" table by team name
            SELECT id INTO tmp_team_id FROM Teams WHERE name = tmp_record.team;

            -- Insert into "Cars" with FK team_id
            INSERT INTO Cars (name, team_id, engine, power_w, weight_kg)
                VALUES (
                    tmp_record.name,
                    tmp_team_id,
                    tmp_record.engine,
                    tmp_record.power_w,
                    tmp_record.weight_kg
                );
        END LOOP;

    -- Cleanup temp table and rethrow an informative error
    EXCEPTION
        WHEN OTHERS THEN
            DROP TABLE IF EXISTS Tmp_Cars;
            RAISE EXCEPTION 'Error occurred while loading "Cars" table from CSV file "%": %.',
                cars_csv_path, SQLERRM;

    END;

    -- Cleanup temp table
    DROP TABLE IF EXISTS Tmp_Cars;

    -- Output success message
    RAISE NOTICE 'Table "Cars" successfully loaded from CSV file "%"!', cars_csv_path;
END;
$$;
