------------------------------------------------------------------------------------------------------------------------
/*
Query 4 – Average Points per Engine Type.

Description:
    This analytical query calculates, for each car engine type used during the
    2018 Formula 1 season, the average number of points scored in all races.
    The result is rounded to two decimal places and sorted from highest to lowest.

Workflow:
    1. Join "Cars" with "Drivers" so each driver is associated with their car engine.
    2. Join with "Race_Results" to retrieve the driver's race scores.
    3. Group rows by engine type.
    4. Compute the average score per engine using AVG(score).
    5. Round the result to two decimal places using ROUND(..., 2).
    6. Sort the final output by average score descending.

Output:
    - engine – name of the engine used by a car.
    - avg_score – average number of points earned with this engine (rounded to 2 decimals).
*/
------------------------------------------------------------------------------------------------------------------------

SELECT
    c.engine AS engine,
    ROUND(AVG(rr.score), 2) AS avg_score

FROM
    Race_Results rr
JOIN
    Drivers d ON d.id = rr.driver_id
JOIN
    Cars c ON c.team_id = d.team_id

GROUP BY
    c.engine

ORDER BY
    avg_score DESC;
