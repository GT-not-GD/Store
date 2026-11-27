-- ulib/timer.lua
-- Rate limiting and time formatting.
--
--   local Timer = require("ulib.timer")
--   local every_second = Timer.Every(1)                        -- uses os.clock
--   local every_tick = Timer.Every(0.5, GameRules.GetGameTime) -- uses game time
--   if every_second() then ... end
--   Timer.Format(754) --> "12:34"

local Timer = {}

-- Return a function that yields true at most once every interval seconds.
-- clock: time source, defaulting to os.clock.
function Timer.Every(interval, clock)
    clock = clock or os.clock
    local next_time = -math.huge
    return function()
        local now = clock()
        -- Time moved backwards (a new match for the game clock); do not wait for the old timestamp.
        if now >= next_time or next_time - now > interval then
            next_time = now + interval
            return true
        end
        return false
    end
end

-- Seconds to "m:ss": 754.3 -> "12:34", -35 -> "-0:35".
function Timer.Format(seconds)
    local sign = seconds < 0 and "-" or ""
    seconds = math.floor(math.abs(seconds))
    return ("%s%d:%02d"):format(sign, seconds // 60, seconds % 60)
end

return Timer
