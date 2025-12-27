-- Set logging level to NOTICE
SET client_min_messages TO NOTICE;

------------------------------------------------------------------------------------------------------------------------
/*
Table load scripts for PostgreSQL – Formula 1 2018 DB.

This block calls dedicated loader queries for each table:
    - "Teams"
    - "Races"
    - "Cars"
    - "Drivers"
    - "Race_Results"

Workflow:
    1. Creates a TEMP staging table matching its CSV structure.
    2. Uses COPY ... FROM ... WITH (FORMAT csv, HEADER true) to load raw CSV rows.
    3. Validates data and resolves foreign keys (Teams.id, Races.id, Drivers.id).
    4. Inserts processed rows into the real destination table.
    5. Drops the temporary table.
    6. Relies on DB constraints (FKs, CHECKs, UNIQUE) for integrity.
*/
------------------------------------------------------------------------------------------------------------------------

DO $$

DECLARE
    DATA_DIR_PATH CONSTANT TEXT := '/f1_2018_db/data';

    TEAMS_CSV_PATH CONSTANT TEXT := DATA_DIR_PATH || '/teams.csv';
    RACES_CSV_PATH CONSTANT TEXT := DATA_DIR_PATH || '/races.csv';
    CARS_CSV_PATH CONSTANT TEXT := DATA_DIR_PATH || '/cars.csv';
    DRIVERS_CSV_PATH CONSTANT TEXT := DATA_DIR_PATH || '/drivers.csv';
    RACE_RESULTS_CSV_PATH CONSTANT TEXT := DATA_DIR_PATH || '/race_results.csv';

BEGIN
    --------------------------------------------------------------------------------------------------------------------
    -- 1. Load constructor teams
    --------------------------------------------------------------------------------------------------------------------

    CALL load_teams_table_from_csv(TEAMS_CSV_PATH);

    --------------------------------------------------------------------------------------------------------------------
    -- 2. Load races
    --------------------------------------------------------------------------------------------------------------------

    CALL load_races_table_from_csv(RACES_CSV_PATH);

    --------------------------------------------------------------------------------------------------------------------
    -- 3. Load cars (FK → Teams.id via team_id)
    --------------------------------------------------------------------------------------------------------------------

    CALL load_cars_table_from_csv(CARS_CSV_PATH);

    --------------------------------------------------------------------------------------------------------------------
    -- 4. Load drivers (FK → Teams.id via team_id)
    --------------------------------------------------------------------------------------------------------------------

    CALL load_drivers_table_from_csv(DRIVERS_CSV_PATH);

    --------------------------------------------------------------------------------------------------------------------
    -- 5. Load race results (FK → Races.id & Drivers.id)
    --------------------------------------------------------------------------------------------------------------------

    CALL load_race_results_table_from_csv(RACE_RESULTS_CSV_PATH);

    --------------------------------------------------------------------------------------------------------------------
    -- Final success message
    --------------------------------------------------------------------------------------------------------------------

    RAISE NOTICE
        'DB "Formula 1 2018" successfully loaded from CSV files: %, %, %, %, %!',
        TEAMS_CSV_PATH, RACES_CSV_PATH, CARS_CSV_PATH, DRIVERS_CSV_PATH, RACE_RESULTS_CSV_PATH;

    --------------------------------------------------------------------------------------------------------------------
    --------------------------------------------------------------------------------------------------------------------
END $$;
