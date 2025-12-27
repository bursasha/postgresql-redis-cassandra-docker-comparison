/*
Procedure to load data from a CSV file into the "Races" table.

This PL/pgSQL procedure loads data from a specified CSV file into the "Races" table.
It uses a temporary staging table to buffer the raw CSV data before inserting rows
into the real "Races" table.

CSV format (races.csv):
    date,country,city,track,temperature_c,was_rainy,laps,fans

Parameters:
    - races_csv_path: absolute path to the CSV file containing the races' data.

Workflow:
    1. Create a temporary table "Tmp_Races" with columns matching the CSV file.
    2. Use COPY to load data from CSV into "Tmp_Races".
    3. For each row in "Tmp_Races" insert a new row into "Races".
    4. Drop the temporary table.
    5. Print a NOTICE on success.
*/

CREATE OR REPLACE PROCEDURE load_races_table_from_csv(races_csv_path TEXT)
LANGUAGE plpgsql
AS $$

DECLARE
    tmp_record RECORD;

BEGIN
    -- Create a temporary table to load raw CSV data
    CREATE TEMP TABLE Tmp_Races (
        date DATE,
        country VARCHAR(20),
        city VARCHAR(20),
        track VARCHAR(40),
        temperature_c INTEGER,
        was_rainy BOOLEAN,
        laps INTEGER,
        fans INTEGER
    );

    BEGIN
        -- Load data from CSV into temporary table
        EXECUTE format(
            'COPY Tmp_Races ('
            || ' date, country, city, track,'
            || ' temperature_c, was_rainy, laps, fans'
            || ' ) FROM %L WITH (FORMAT csv, HEADER true)',
            races_csv_path
        );

        -- Process staging rows and insert into "Races"
        FOR tmp_record IN (SELECT * FROM Tmp_Races) LOOP
            INSERT INTO Races (date, country, city, track, temperature_c, was_rainy, laps, fans)
                VALUES (
                    tmp_record.date,
                    tmp_record.country,
                    tmp_record.city,
                    tmp_record.track,
                    tmp_record.temperature_c,
                    tmp_record.was_rainy,
                    tmp_record.laps,
                    tmp_record.fans
                );
        END LOOP;

    -- Cleanup temp table and rethrow an informative error
    EXCEPTION
        WHEN OTHERS THEN
            DROP TABLE IF EXISTS Tmp_Races;
            RAISE EXCEPTION 'Error occurred while loading "Races" table from CSV file "%": %.',
                races_csv_path, SQLERRM;

    END;

    -- Cleanup temp table
    DROP TABLE IF EXISTS Tmp_Races;

    -- Output success message
    RAISE NOTICE 'Table "Races" successfully loaded from CSV file "%"!', races_csv_path;
END;
$$;
