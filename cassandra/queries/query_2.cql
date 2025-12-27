------------------------------------------------------------------------------------------------------------------------
-- Query 2 – Maximum Season Budget Across Teams.

-- Description:
--     This analytical query shows the highest season budget (season_budget_usd)
--     among all Formula 1 teams stored in the "Teams" table.

-- Workflow:
--     1. Work on the "Teams" table in the f1_2018_keyspace.
--     2. Use the aggregate function MAX(season_budget_usd) to compute the
--        largest budget value.
--     3. Note: this query performs a full scan of the table and therefore
--        triggers a server-side warning in Cassandra because it does not
--        restrict the partition key.

-- Output:
--     - max_team_season_budget_usd – the largest recorded season budget.

-- Usage:
--     - From inside the container:
--           cqlsh -f /f1_2018_keyspace/queries/query_2.cql
------------------------------------------------------------------------------------------------------------------------

-- Use the correct keyspace
USE f1_2018_keyspace;


SELECT
    MAX(season_budget_usd) AS max_team_season_budget_usd

FROM
    Teams;
