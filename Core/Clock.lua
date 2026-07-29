local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Core/Clock.lua")

local registration = Ki.registerModule("Core.Clock", { "Core.Result" }, function(dependencies)
    local Result = dependencies["Core.Result"]
    local Clock = {}

    function Clock.validate(clock)
        if type(clock) ~= "table" or type(clock.now) ~= "function" then
            return Result.err("invalid_clock")
        end
        local ok, value = pcall(clock.now, clock)
        if not ok or type(value) ~= "number" or value < 0 then
            return Result.err("invalid_clock_value")
        end
        return Result.ok(clock)
    end

    function Clock.now(clock)
        local valid = Clock.validate(clock)
        if not valid.ok then
            return valid
        end
        return Result.ok(clock:now())
    end

    return Clock
end)

assert(registration.ok, registration.code)
