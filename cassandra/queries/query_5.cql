------------------------------------------------------------------------------------------------------------------------
-- Query 5 – Race Records With High Start Position (≥ 10).

-- Description:
--     This analytical query lists all race results in which:
--         1) A race record was set (was_race_record = true).
--         2) The driver started from at least the 10th position (start_position ≥ 10).

--     This highlights exceptional performances where drivers set a race record
--     despite starting deep in the grid — an interesting metric for identifying
--     unusually strong race pace or strategic advantage.

-- Workflow:
--     1. Query the "Race_Results" table.
--     2. Filter rows using two conditions:
--          - was_race_record = true.
--          - start_position ≥ 10.
--     3. Return for each matching case:
--          - track,
--          - driver,
--          - start_position,
--          - finish_position.

-- Notes:
--     - Neither "was_race_record" nor "start_position" is part of the PRIMARY KEY.
--     - Therefore Cassandra cannot serve this query from partition-restricted data
--       and must scan the table, requiring ALLOW FILTERING.
--     - ALLOW FILTERING makes sense here only because the dataset is small
--       (Formula 1 season). It should not be used for large production tables.

-- Output:
--     - One row per race in which:
--           (was_race_record = true) AND (start_position ≥ 10).

-- Usage:
--     - From inside the container:
--           cqlsh -f /f1_2018_keyspace/queries/query_5.cql
------------------------------------------------------------------------------------------------------------------------

-- Use the correct keyspace
USE f1_2018_keyspace;


SELECT
    track AS track,
    driver AS driver,
    start_position AS start_position,
    finish_position AS finish_position

FROM
    Race_Results

WHERE
    was_race_record = true
    AND start_position >= 10

ALLOW FILTERING;
