------------------------------------------------------------------------------------------------------------------------
-- Query 4 – Power-to-Weight Ratio for All Cars.

-- Description:
--     This analytical query computes the power-to-weight ratio for every car
--     in the "Cars" table, using the formula:

--         power_to_weight_ratio = CAST(power_w AS double) / weight_kg

--     Cassandra does not allow implicit arithmetic on integer columns, so
--     the engine power (power_w) must be explicitly cast to DOUBLE.

-- Workflow:
--     1. Read all rows from the "Cars" table.
--     2. Compute the power-to-weight ratio for each car.
--     3. Return each car together with:
--          - its team,
--          - engine type,
--          - computed ratio.
--     4. NOTE:
--          - This query does *not* sort the results and does *not* limit them.
--            Every row is returned as stored in Cassandra.

-- Output:
--     - car – car name.
--     - team – team that built the car.
--     - engine – engine type used.
--     - power_to_weight_ratio – computed ratio (higher = better performance).

-- Usage:
--     From inside the container:
--         cqlsh -f /f1_2018_keyspace/queries/query_4.cql
------------------------------------------------------------------------------------------------------------------------

-- Use the correct keyspace
USE f1_2018_keyspace;


SELECT
    name AS car,
    team AS team,
    engine AS engine,
    CAST(power_w AS double) / weight_kg AS power_to_weight_ratio

FROM
    Cars;
