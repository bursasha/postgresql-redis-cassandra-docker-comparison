------------------------------------------------------------------------------------------------------------------------
/*
Query 2 – Top 2 Teams With the Lowest Total Driver Scores Sorted by Team Names.

Description:
    This analytical query identifies:
        1) The two teams whose drivers earned the FEWEST total points across all races.
        2) The names of the cars produced by these teams.
        3) The total points earned on these cars.

Workflow:
    1. Join "Drivers" with "Race_Results" to compute total points per driver.
    2. Aggregate driver scores by team_id to compute total team points.
    3. Select the two teams with the lowest total driver score.
    4. Join those teams with "Cars" to retrieve their car names.
    5. Calculate total points earned by all drivers who drove each car.
    6. Sort the final output by team name.

Output:
    - lowest_score_team – name of the team.
    - lowest_score_car – name of each car belonging to that team.
    - total_team_score – total points earned by all drivers of that team.
*/
------------------------------------------------------------------------------------------------------------------------

WITH

two_lowest_team_scores AS (
    SELECT
        d.team_id AS team_id,
        SUM(rr.score) AS total_team_score

    FROM
        Race_Results rr
    JOIN
        Drivers d ON d.id = rr.driver_id

    GROUP BY
        d.team_id

    ORDER BY
        total_team_score ASC

    LIMIT 2
)

SELECT
    t.name AS lowest_score_team,
    c.name AS lowest_score_car,
    tlts.total_team_score AS total_team_score

FROM
    two_lowest_team_scores tlts
JOIN
    Teams t ON t.id = tlts.team_id
JOIN
    Cars c ON c.team_id = tlts.team_id

ORDER BY
    lowest_score_team ASC;
