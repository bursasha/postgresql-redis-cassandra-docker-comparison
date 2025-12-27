------------------------------------------------------------------------------------------------------------------------
-- Query 3 – Average Points per Engine Type.

-- Description:
--     This analytical query calculates, for each car engine type used during the
--     2018 Formula 1 season, the average number of points scored in all races.
--     The result is rounded to two decimal places and sorted from highest to lowest.

-- Workflow:
--     1. Build a mapping team_id -> engine:
--         - SCAN cursor MATCH "cars:*" COUNT 100
--         - For each car:
--               a) Read team_id and engine via HGET.
--               b) Store engine in a Lua map: team_engines[team_id] = engine.
--     2. Scan over all race_results:* keys:
--         - SCAN cursor MATCH "race_results:*" COUNT 100
--         - For each race_result:
--               a) Read driver_id and score via HGET.
--               b) Read driver's team_id from drivers:<driver_id>.
--               c) Look up engine from team_engines[team_id].
--               d) Accumulate:
--                    engine_scores[engine].total_score += score
--                    engine_scores[engine].total_races += 1
--     3. For each engine in engine_scores:
--           - Compute average = total_score / race_count.
--           - Round to 2 decimals.
--     4. Put all [engine, avg_score] into a list and sort it by avg_score DESC.

-- Output:
--     - The script returns an array of rows, where each row is:
--           [ engine, avg_score ]

-- Usage:
--     - Run it directly with redis-cli using the --eval option:
--           redis-cli -a ${REDIS_PASSWORD} --eval query_3.lua
------------------------------------------------------------------------------------------------------------------------

local cursor = '0'

-- 1. Build mapping: team_id -> engine (from cars:*)

local team_engines = {}

repeat
    local scan_result = redis.call('SCAN', cursor, 'MATCH', 'cars:*', 'COUNT', 100)
    cursor = scan_result[1]
    local cars = scan_result[2]

    for _, car_key in ipairs(cars)
    do
        local team_id = redis.call('HGET', car_key, 'team_id')
        local engine = redis.call('HGET', car_key, 'engine')

        team_engines[team_id] = engine
    end
until cursor == '0'

-- 2. Aggregate total scores and race counts per engine from race_results + drivers

local engine_scores = {}

repeat
    local scan_result = redis.call('SCAN', cursor, 'MATCH', 'race_results:*', 'COUNT', 100)
    cursor = scan_result[1]
    local race_results = scan_result[2]

    for _, race_result_key in ipairs(race_results)
    do
        -- Read driver_id and score
        local driver_id = redis.call('HGET', race_result_key, 'driver_id')
        local score_str = redis.call('HGET', race_result_key, 'score')
        local score = tonumber(score_str)

        local driver_key = 'drivers:' .. driver_id
        local team_id = redis.call('HGET', driver_key, 'team_id')

        local engine = team_engines[team_id]

        if not engine_scores[engine]
        then
            engine_scores[engine] = {
                total_score = 0,
                total_races = 0
            }
        end

        engine_scores[engine].total_score = engine_scores[engine].total_score + score
        engine_scores[engine].total_races = engine_scores[engine].total_races + 1
    end
until cursor == '0'

-- 3. Compute average score per engine and put into a list

local engine_avg_score_list = {}

for engine, stats in pairs(engine_scores)
do
    local avg_score = stats.total_score / stats.total_races
    local avg_score_str = string.format('%.2f', avg_score)

    table.insert(engine_avg_score_list, {
        engine = engine,
        avg_score = avg_score_str
    })
end

-- 4. Sort by avg_score DESC (from highest to lowest)

table.sort(engine_avg_score_list, function(a, b)
    return a.avg_score > b.avg_score
end)

-- 5. Build final result rows: [ engine, avg_score ]

local result = {}

for _, entry in ipairs(engine_avg_score_list)
do
    table.insert(result, {
        entry.engine,
        entry.avg_score
    })
end

return result
