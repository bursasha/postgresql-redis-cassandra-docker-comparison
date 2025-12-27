------------------------------------------------------------------------------------------------------------------------
-- Query 1 – Rainy & Hot Races.

-- Description:
--     This analytical query returns:
--         1) The number of races that:
--             - took place in the rain (was_rainy = TRUE).
--             - had air temperature > 25°C.
--         2) The total number of fans who attended those races.

-- Workflow:
--     1. Work on the "Races" table in the f1_2018_keyspace.
--     2. Filter rows where:
--          - was_rainy = TRUE.
--          - temperature_c > 25.
--        NOTE: Both columns are regular (non-key) columns, therefore
--              ALLOW FILTERING is required in Cassandra to enable this scan.
--     3. Use:
--          - COUNT(*) to count matching races.
--          - SUM(fans) to aggregate total attendance.

-- Output:
--     - total_rainy_hot_races – number of rainy & hot races.
--     - total_fans – total attendance across those races.

-- Usage:
--     - From inside the container:
--           cqlsh -f /f1_2018_keyspace/queries/query_1.cql
------------------------------------------------------------------------------------------------------------------------

-- Use the correct keyspace
USE f1_2018_keyspace;


SELECT
    COUNT(*) AS total_rainy_hot_races,
    SUM(fans) AS total_fans

FROM
    Races

WHERE
    was_rainy = true
    AND temperature_c > 25

ALLOW FILTERING;
