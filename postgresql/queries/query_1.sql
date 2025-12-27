------------------------------------------------------------------------------------------------------------------------
/*
Query 1 – Rainy & Hot Races.

Description:
    This analytical query returns:
        1) The number of races that:
            - took place in the rain (was_rainy = TRUE).
            - had air temperature > 25°C.
        2) The total number of fans who attended those races.

Workflow:
    1. Filter rows from "Races" where:
        - was_rainy = TRUE.
        - temperature_c > 25.
    2. Count the number of such races.
    3. Sum the "fans" column.

Output:
    - total_rainy_hot_races – number of rainy & hot races.
    - total_fans – total attendance across those races.
*/
------------------------------------------------------------------------------------------------------------------------

SELECT
    COUNT(*) AS total_rainy_hot_races,
    SUM(fans) AS total_fans

FROM
    Races

WHERE
    was_rainy = TRUE
    AND temperature_c > 25;
