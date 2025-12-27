/*
Procedure to load data from a CSV file into the "Teams" table.

This PL/pgSQL procedure loads data from a specified CSV file into the "Teams" table.
It uses a temporary staging table to buffer the raw CSV data before inserting rows
into the real "Teams" table.

CSV format (teams.csv):
    name,nation,headquarters_country,headquarters_city,
    team_director,technical_director,season_budget_usd

Parameters:
    - teams_csv_path: absolute path to the CSV file containing the teams' data.

Workflow:
    1. Create a temporary table "Tmp_Teams" with columns matching the CSV file.
    2. Use COPY to load data from CSV into "Tmp_Teams".
    3. For each row in "Tmp_Teams" insert a new row into "Teams".
    4. Drop the temporary table.
    5. Print a NOTICE on success.
*/

CREATE OR REPLACE PROCEDURE load_teams_table_from_csv(teams_csv_path TEXT)
LANGUAGE plpgsql
AS $$

DECLARE
    tmp_record RECORD;

BEGIN
    -- Create a temporary table to load raw CSV data
    CREATE TEMP TABLE Tmp_Teams (
        name VARCHAR(30),
        nation VARCHAR(20),
        headquarters_country VARCHAR(20),
        headquarters_city VARCHAR(20),
        team_director VARCHAR(20),
        technical_director VARCHAR(20),
        season_budget_usd INTEGER
    );

    BEGIN
        -- Load data from CSV into temporary table
        EXECUTE format(
            'COPY Tmp_Teams ('
            || ' name, nation, headquarters_country, headquarters_city,'
            || ' team_director, technical_director, season_budget_usd'
            || ' ) FROM %L WITH (FORMAT csv, HEADER true)',
            teams_csv_path
        );

        -- Process staging rows and insert into "Teams"
        FOR tmp_record IN (SELECT * FROM Tmp_Teams) LOOP
            INSERT INTO Teams (name, nation, headquarters_country, headquarters_city,
                               team_director, technical_director, season_budget_usd)
                VALUES (
                    tmp_record.name,
                    tmp_record.nation,
                    tmp_record.headquarters_country,
                    tmp_record.headquarters_city,
                    tmp_record.team_director,
                    tmp_record.technical_director,
                    tmp_record.season_budget_usd
                );
        END LOOP;

    -- Cleanup temp table and rethrow an informative error
    EXCEPTION
        WHEN OTHERS THEN
            DROP TABLE IF EXISTS Tmp_Teams;
            RAISE EXCEPTION 'Error occurred while loading "Teams" table from CSV file "%": %.',
                teams_csv_path, SQLERRM;

    END;

    -- Cleanup temp table
    DROP TABLE IF EXISTS Tmp_Teams;

    -- Output success message
    RAISE NOTICE 'Table "Teams" successfully loaded from CSV file "%"!', teams_csv_path;
END;
$$;
