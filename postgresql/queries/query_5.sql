------------------------------------------------------------------------------------------------------------------------
/*
Query 5 – Average Season Points: Non-Champions vs. Champions.

Description:
    This analytical query compares driver performance based on championship history.
    It returns:
        1) The average number of points scored in the 2018 season by drivers
           who have NEVER been champions before (championships = 0).
        2) The average number of points scored in the 2018 season by drivers
           who HAVE been champions at least once (championships > 0).

    The comparison is made on the level of total season points per driver.

Workflow:
    1. Aggregate "Race_Results" by driver_id to compute total season points for each driver.
    2. Join the aggregated totals with "Drivers" to obtain the championships count.
    3. Split drivers into two groups using CASE:
        - non-champions: championships = 0
        - champions: championships > 0
    4. Compute the average total season points per driver in each group using AVG(...).
    5. Round both averages to two decimal places.

Output:
    - avg_non_champion_score – average total season points of drivers who have 0 championships.
    - avg_champion_score – average total season points of drivers with ≥ 1 championship.
*/
------------------------------------------------------------------------------------------------------------------------

WITH

driver_scores AS (
    SELECT
        rr.driver_id AS driver_id,
        SUM(rr.score) AS total_score

    FROM
        Race_Results rr

    GROUP BY
        rr.driver_id
)

SELECT
    ROUND(
        AVG(
            CASE
                WHEN d.championships = 0 THEN ds.total_score
            END
        ),
        2
    ) AS avg_non_champion_score,
    ROUND(
        AVG(
            CASE
                WHEN d.championships > 0 THEN ds.total_score
            END
        ),
        2
    ) AS avg_champion_score

FROM
    driver_scores ds
JOIN
    Drivers d ON d.id = ds.driver_id;
