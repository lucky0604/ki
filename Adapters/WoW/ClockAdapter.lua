local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Adapters/WoW/ClockAdapter.lua")

local registration = Ki.registerModule(
    "Adapters.WoW.ClockAdapter",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local ClockAdapter = { contractVersion = 1 }

        function ClockAdapter:now()
            if type(GetTime) ~= "function" then
                return 0
            end
            local ok, value = pcall(GetTime)
            if not ok or type(value) ~= "number" or value < 0 then
                return 0
            end
            return value
        end

        function ClockAdapter:status()
            return type(GetTime) == "function" and Result.ok("available")
                or Result.err("clock_api_unavailable")
        end

        return ClockAdapter
    end
)

assert(registration.ok, registration.code)
