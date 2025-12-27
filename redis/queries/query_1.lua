------------------------------------------------------------------------------------------------------------------------
-- Query 1 – Rainy & Hot Races.

-- Description:
--     This analytical query returns:
--         1) The number of races that:
--             - took place in the rain (was_rainy = TRUE).
--             - had air temperature > 25°C.
--         2) The total number of fans who attended those races.

-- Workflow:
--     1. Initialize counters:
--         - total_races = 0
--         - total_fans = 0
--     2. Iterate over all keys matching "races:*" using SCAN (cursor-based, non-blocking scan):
--         - SCAN cursor MATCH "races:*" COUNT 100
--         - For each returned key:
--               a) Read fields "was_rainy", "temperature_c", "fans" via HGET.
--               b) Convert "temperature_c" and "fans" to numeric form using tonumber().
--               c) Apply filter:
--                  - was_rainy == "true"
--                  - temperature_c > 25
--               d) If the race matches:
--                  - Increment total_races by 1.
--                  - Add fans to total_fans.
--     3. Continue scanning until SCAN returns cursor "0" (end of iteration).

-- Output:
--     - The script returns a two-element output:
--           1) total_rainy_hot_races – number of rainy races with temperature > 25°C.
--           2) total_fans – total attendance across those races.

-- Usage:
--     - Run it directly with redis-cli using the --eval option:
--           redis-cli -a ${REDIS_PASSWORD} –eval query_1.lua
------------------------------------------------------------------------------------------------------------------------

local cursor = '0'
local total_rainy_hot_races = 0
local total_fans = 0

repeat
    -- Efficient scan
    local scan_result = redis.call('SCAN', cursor, 'MATCH', 'races:*', 'COUNT', 100)
    cursor = scan_result[1]
    local races = scan_result[2]

    for _, race_key in ipairs(races)
    do
        -- Read fields
        local was_rainy = redis.call('HGET', race_key, 'was_rainy')
        local temperature_c = redis.call('HGET', race_key, 'temperature_c')
        local fans = redis.call('HGET', race_key, 'fans')

        -- Convert values
        if was_rainy == 'true' and tonumber(temperature_c) > 25
        then
            total_rainy_hot_races = total_rainy_hot_races + 1
            total_fans = total_fans + tonumber(fans)
        end
    end

until cursor == '0'

return { total_rainy_hot_races, total_fans }
