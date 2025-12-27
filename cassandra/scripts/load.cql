------------------------------------------------------------------------------------------------------------------------
/*
Data load script for Cassandra – Formula 1 2018 DB.

This script loads CSV data into the Cassandra tables:
    - "Teams".
    - "Races".
    - "Cars".
    - "Drivers".
    - "Race_Results".

IMPORTANT NOTES vs PostgreSQL:
    - There are no stored procedures or DO blocks in CQL.
      We cannot use variables or loops; we simply execute COPY statements.
    - The CSV files must be accessible from inside the Cassandra container
      at the specified absolute paths.
    - The CSV header line must either:
          a) match the column list explicitly specified in COPY, or
          b) match the table column names if no column list is given.
    - There are no constraints (FK / CHECK / UNIQUE), so integrity must be
      ensured by the CSV contents and the application logic.

How to run:
    - Inside the Cassandra Docker container:
          cqlsh -f /f1_2018_keyspace/scripts/load.cql
*/
------------------------------------------------------------------------------------------------------------------------

-- Use the correct keyspace
USE f1_2018_keyspace;

------------------------------------------------------------------------------------------------------------------------
-- 1. Load teams table into "Teams"

-- Expected CSV columns (header row):
--     name,nation,headquarters_country,headquarters_city,
--     team_director,technical_director,season_budget_usd
------------------------------------------------------------------------------------------------------------------------

COPY
    Teams (
        name,
        nation,
        headquarters_country,
        headquarters_city,
        team_director,
        technical_director,
        season_budget_usd
    )

FROM
    '/f1_2018_keyspace/data/teams.csv'

WITH
    HEADER = TRUE
    AND DELIMITER = ',';

------------------------------------------------------------------------------------------------------------------------
-- 2. Load races table into "Races"

-- Expected CSV columns:
--     track,date,country,city,temperature_c,was_rainy,laps,fans
------------------------------------------------------------------------------------------------------------------------

COPY
    Races (
        date,
        country,
        city,
        track,
        temperature_c,
        was_rainy,
        laps,
        fans
    )

FROM
    '/f1_2018_keyspace/data/races.csv'

WITH
    HEADER = TRUE
    AND DELIMITER = ',';

------------------------------------------------------------------------------------------------------------------------
-- 3. Load cars table into "Cars"

-- Expected CSV columns:
--     name,team,engine,power_w,weight_kg
------------------------------------------------------------------------------------------------------------------------

COPY
    Cars (
        name,
        team,
        engine,
        power_w,
        weight_kg
    )

FROM
    '/f1_2018_keyspace/data/cars.csv'

WITH
    HEADER = TRUE
    AND DELIMITER = ',';

------------------------------------------------------------------------------------------------------------------------
-- 4. Load drivers table into "Drivers"

-- Expected CSV columns:
--     name,birthdate,height_cm,weight_kg,
--     nationality_country,nationality_city,team,championships
------------------------------------------------------------------------------------------------------------------------

COPY
    Drivers (
        name,
        birthdate,
        height_cm,
        weight_kg,
        nationality_country,
        nationality_city,
        team,
        championships
    )

FROM
    '/f1_2018_keyspace/data/drivers.csv'

WITH
    HEADER = TRUE
    AND DELIMITER = ',';

------------------------------------------------------------------------------------------------------------------------
-- 5. Load race results table into "Race_Results"

-- Expected CSV columns:
--     track,driver,start_position,finish_position,score,was_race_record
------------------------------------------------------------------------------------------------------------------------

COPY
    Race_Results (
        track,
        driver,
        start_position,
        finish_position,
        score,
        was_race_record
    )

FROM
    '/f1_2018_keyspace/data/race_results.csv'

WITH
    HEADER = TRUE
    AND DELIMITER = ',';
