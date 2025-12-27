------------------------------------------------------------------------------------------------------------------------
-- Query 4 – Average Season Points: Non-Champions vs. Champions.

-- Description:
--     This analytical query compares driver performance based on championship history.
--     It returns:
--         1) The average number of points scored in the 2018 season by drivers
--            who have NEVER been champions before (championships = 0).
--         2) The average number of points scored in the 2018 season by drivers
--            who HAVE been champions at least once (championships > 0).

--     The comparison is made on the level of total season points per driver.

-- Workflow:
--     1. Aggregate "race_results:*" by driver_id to compute total season points for each driver:
--         - SCAN cursor MATCH "race_results:*" COUNT 100
--         - For each race result:
--               a) Read driver_id and score via HGET.
--               b) Accumulate SUM(score) per driver_id in a Lua table driver_scores[driver_id].
--     2. For each driver_id in driver_scores:
--         - Read championships from drivers:<driver_id>.championships.
--         - If championships = 0:
--              - Add driver's total_score to total_non_champion_score and increment non_champions.
--           Else if championships > 0:
--              - Add driver's total_score to total_champion_score and increment champions.
--     3. Compute:
--         - avg_non_champion_score = total_non_champion_score / non_champions (if count > 0, else 0).
--         - avg_champion_score = total_champion_score / champions (if count > 0, else 0).
--     4. Round both averages to two decimals using string.format('%.2f', ...).

-- Output:
--     - The script returns a two-element array:
--         { avg_non_champion_score, avg_champion_score }
--       where both values are strings formatted with 2 decimal places.

-- Usage:
--     - Run it directly with redis-cli using the --eval option:
--           redis-cli -a ${REDIS_PASSWORD} --eval query_4.lua
------------------------------------------------------------------------------------------------------------------------

local cursor = '0'

-- 1. Aggregate total season scores per driver_id from race_results:*

local driver_scores = {}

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

        local current_driver_score = driver_scores[driver_id] or 0
        driver_scores[driver_id] = current_driver_score + score
    end
until cursor == '0'

-- 2. Split drivers into non-champions and champions and accumulate totals

local total_non_champion_score = 0
local non_champions = 0
local total_champion_score = 0
local champions = 0

for driver_id, total_driver_score in pairs(driver_scores)
do
    local driver_key = 'drivers:' .. driver_id
    local championships_str = redis.call('HGET', driver_key, 'championships')
    local championships = tonumber(championships_str)

    if championships == 0
    then
        total_non_champion_score = total_non_champion_score + total_driver_score
        non_champions = non_champions + 1
    elseif championships > 0
    then
        total_champion_score = total_champion_score + total_driver_score
        champions = champions + 1
    end
end

-- 3. Compute averages (protect against division by zero)

local avg_non_champion_score = 0
local avg_champion_score = 0

if non_champions > 0
then
    avg_non_champion_score = total_non_champion_score / non_champions
end

if champions > 0
then
    avg_champion_score = total_champion_score / champions
end

-- 4. Round to 2 decimals and build final result

local avg_non_champion_score_str = string.format('%.2f', avg_non_champion_score)
local avg_champion_score_str = string.format('%.2f', avg_champion_score)

return { avg_non_champion_score_str, avg_champion_score_str }
