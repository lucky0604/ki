local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Simulator/FailureReporter.lua")

local registration = Ki.registerModule("Simulator.FailureReporter", {}, function()
    local FailureReporter = {}

    function FailureReporter.create(options)
        options = options or {}
        local recent = {}
        local events = options.events or {}
        local finish = options.eventIndex or #events
        local start = math.max(1, finish - 9)
        for index = start, finish do
            local event = events[index]
            if event ~= nil then
                recent[#recent + 1] = {
                    index = index,
                    at = event.at,
                    type = event.type,
                }
            end
        end
        return {
            scenario = options.scenario,
            source = options.source,
            sourceBuild = options.sourceBuild,
            eventIndex = options.eventIndex,
            clock = options.clock,
            code = options.code,
            firstDifference = options.firstDifference,
            recentEvents = recent,
            seed = options.seed,
        }
    end

    return FailureReporter
end)

assert(registration.ok, registration.code)
