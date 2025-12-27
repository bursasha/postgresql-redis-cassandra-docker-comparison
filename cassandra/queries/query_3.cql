------------------------------------------------------------------------------------------------------------------------
-- Query 3 – Driver Physical Metrics (Height & Weight Statistics).

-- Description:
--     This analytical query computes statistics for all Formula 1 drivers:
--         - Minimum height (cm)
--         - Maximum height (cm)
--         - Average height (cm)
--         - Minimum weight (kg)
--         - Maximum weight (kg)
--         - Average weight (kg)

-- Workflow:
--     1. Read from the "Drivers" table in the f1_2018_keyspace.
--     2. Use built-in Cassandra aggregation functions:
--          - MIN()
--          - MAX()
--          - AVG()

-- Output:
--     - min_height_cm
--     - max_height_cm
--     - avg_height_cm
--     - min_weight_kg
--     - max_weight_kg
--     - avg_weight_kg

-- Usage:
--     From inside the container:
--         cqlsh -f /f1_2018_keyspace/queries/query_3.cql
------------------------------------------------------------------------------------------------------------------------

-- Use the correct keyspace
USE f1_2018_keyspace;


SELECT
    MIN(height_cm) AS min_height_cm,
    MAX(height_cm) AS max_height_cm,
    AVG(height_cm) AS avg_height_cm,

    MIN(weight_kg) AS min_weight_kg,
    MAX(weight_kg) AS max_weight_kg,
    AVG(weight_kg) AS avg_weight_kg

FROM
    Drivers;
