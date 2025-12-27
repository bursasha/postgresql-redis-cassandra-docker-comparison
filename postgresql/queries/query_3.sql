------------------------------------------------------------------------------------------------------------------------
/*
Query 3 – Shortest-Lap Record Race per Driver.

Description:
    This analytical query returns, for every driver who set at least one race record
    during the 2018 season, information about the race with the FEWEST number of laps
    among their record-setting races with descending score ordering, ascending driver
    ordering and ascending date ordering.

Workflow:
    1. record_races:
        - Join "Race_Results" with "Races".
        - Filter only rows where rr.was_race_record = TRUE
          (i.e. the driver set a race record in that race).
        - Project driver_id, race_id, score, date, country, city, laps.
    2. min_lap_record_drivers:
        - Group record_races per driver_id.
        - Compute the minimal number of laps (min_laps) among that driver's record races.
    3. min_lap_record_races:
        - Join min_lap_record_drivers back to record_races.
        - Keep only races where laps = min_laps for the given driver
          (i.e. the shortest record race for each driver; if there are several, keep all).
    4. Final SELECT:
        - Join the result with "Drivers" to get driver names.
        - Return one row per driver & minimal-lap record race.

Output:
    - driver – full name of the driver.
    - date – date of the race.
    - country – country where the race took place.
    - city – city where the race took place.
    - score – number of points the driver scored in that race.
*/
------------------------------------------------------------------------------------------------------------------------

WITH

record_races AS (
    SELECT
        rr.driver_id AS driver_id,
        rr.race_id AS race_id,
        rr.score AS score,
        r.date AS date,
        r.country AS country,
        r.city AS city,
        r.laps AS laps

    FROM
        Race_Results rr
    JOIN
        Races r ON r.id = rr.race_id

    WHERE
        rr.was_race_record = TRUE
),

min_lap_record_drivers AS (
    SELECT
        driver_id,
        MIN(laps) AS min_laps

    FROM
        record_races

    GROUP BY
        driver_id
),

min_lap_record_races AS (
    SELECT
        rr.driver_id AS driver_id,
        rr.race_id AS race_id,
        rr.date AS date,
        rr.country AS country,
        rr.city AS city,
        rr.score AS score

    FROM
        min_lap_record_drivers mlrd
    JOIN
        record_races rr ON rr.driver_id = mlrd.driver_id
        AND rr.laps = mlrd.min_laps
)

SELECT
    d.name AS driver,
    mlrr.date AS date,
    mlrr.country AS country,
    mlrr.city AS city,
    mlrr.score AS score

FROM
    min_lap_record_races mlrr
JOIN
    Drivers d ON d.id = mlrr.driver_id

ORDER BY
    score DESC,
    driver ASC,
    date ASC;
