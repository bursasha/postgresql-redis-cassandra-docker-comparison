------------------------------------------------------------------------------------------------------------------------
-- Query 2 – Top 2 Teams With the Lowest Total Driver Scores Sorted by Team Names.

-- Description:
--     This analytical query identifies:
--         1) The two teams whose drivers earned the FEWEST total points across all races.
--         2) The names of the cars produced by these teams.
--         3) The total points earned by all drivers of each team.

-- Workflow:
--     1. Scan over all race_results:* keys using SCAN:
--         - SCAN cursor MATCH "race_results:*" COUNT 100
--         - For each race result:
--               a) Read driver_id and score via HGET.
--               b) Read driver's team_id from drivers:<driver_id>.
--               c) Accumulate total score per team_id in a Lua table.
--     2. Transform the team score map into a list and sort it ascending by total score.
--     3. Take the first two entries (two teams with the lowest total score).
--     4. Load all cars once:
--           - SCAN cursor MATCH "cars:*" COUNT 100
--           - Build a mapping: team_id -> [car_name_1, car_name_2, ...].
--     5. For the two selected teams:
--           - Read team name from teams:<team_id>.name.
--           - For each car of that team:
--               - Add a result row: [team_name, car_name, total_team_score].
--     6. Sort the two teams by team_name (alphabetically) before producing final rows,
--        to match "ORDER BY lowest_score_team ASC".

-- Output:
--     - The script returns an array of rows, where each row is:
--           [ lowest_score_team, lowest_score_car, total_team_score ]

-- Usage:
--     - Run it directly with redis-cli using the --eval option:
--           redis-cli -a ${REDIS_PASSWORD} --eval query_2.lua
------------------------------------------------------------------------------------------------------------------------

local cursor = '0'

-- 1. Aggregate total scores per team_id from race_results + drivers

local total_team_scores = {}

repeat
    local scan_result = redis.call('SCAN', cursor, 'MATCH', 'race_results:*', 'COUNT', 100)
    cursor = scan_result[1]
    local race_results = scan_result[2]

    for _, race_result_key in ipairs(race_results)
    do
        -- Read driver_id and score from race_results
        local driver_id = redis.call('HGET', race_result_key, 'driver_id')
        local score_str = redis.call('HGET', race_result_key, 'score')
        local score = tonumber(score_str)

        -- Look up driver's team
        local driver_key = 'drivers:' .. driver_id
        local team_id = redis.call('HGET', driver_key, 'team_id')

        local current_team_score = total_team_scores[team_id] or 0
        total_team_scores[team_id] = current_team_score + score
    end
until cursor == '0'

-- 2. Convert total_team_scores map to a list and sort by total score (ascending)

local total_team_score_list = {}

for team_id, total_team_score in pairs(total_team_scores)
do
    table.insert(total_team_score_list, {
        team_id = team_id,
        total_team_score = total_team_score
    })
end

table.sort(total_team_score_list, function(a, b)
    return a.total_team_score < b.total_team_score
end)

-- 3. Take top 2 teams with the lowest scores and attach team names

local two_lowest_team_score_list = {}
local limit = math.min(2, #total_team_score_list)

for i = 1, limit
do
    local entry = total_team_score_list[i]
    local team_key = 'teams:' .. entry.team_id
    local team_name = redis.call('HGET', team_key, 'name')

    table.insert(two_lowest_team_score_list, {
        team_id = entry.team_id,
        lowest_score_team = team_name,
        total_team_score = entry.total_team_score
    })
end

-- 4. Sort the two selected teams by team name (alphabetically)

table.sort(two_lowest_team_score_list, function(a, b)
    return a.lowest_score_team < b.lowest_score_team
end)

-- 5. Build mapping team_id -> list of car names

local team_cars = {}

repeat
    local scan_result = redis.call('SCAN', cursor, 'MATCH', 'cars:*', 'COUNT', 100)
    cursor = scan_result[1]
    local cars = scan_result[2]

    for _, car_key in ipairs(cars)
    do
        local team_id = redis.call('HGET', car_key, 'team_id')
        local car_name = redis.call('HGET', car_key, 'name')

        if not team_cars[team_id]
        then
            team_cars[team_id] = {}
        end

        table.insert(team_cars[team_id], car_name)
    end
until cursor == '0'

-- 6. Build final result rows: [ lowest_score_team, lowest_score_car, total_team_score ]

local result = {}

for _, entry in ipairs(two_lowest_team_score_list)
do
    local lowest_score_cars = team_cars[entry.team_id]

    for _, lowest_score_car in ipairs(lowest_score_cars)
    do
        table.insert(result, {
            entry.lowest_score_team,
            lowest_score_car,
            entry.total_team_score
        })
    end
end

return result
