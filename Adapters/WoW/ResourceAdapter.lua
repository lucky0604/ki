local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Adapters/WoW/ResourceAdapter.lua")

local registration = Ki.registerModule(
    "Adapters.WoW.ResourceAdapter",
    { "Core.SafeValue", "Adapters.WoW.AdapterUtils" },
    function(dependencies)
        local SafeValue = dependencies["Core.SafeValue"]
        local Utils = dependencies["Adapters.WoW.AdapterUtils"]
        local ResourceAdapter = { contractVersion = 1 }

        function ResourceAdapter:getRunicPower()
            if
                type(UnitPower) ~= "function"
                or type(UnitPowerMax) ~= "function"
                or type(Enum) ~= "table"
                or type(Enum.PowerType) ~= "table"
            then
                return SafeValue.missing("power_api_unavailable")
            end
            local okCurrent, current = pcall(UnitPower, "player", Enum.PowerType.RunicPower)
            local okMaximum, maximum = pcall(UnitPowerMax, "player", Enum.PowerType.RunicPower)
            if not okCurrent or not okMaximum then
                return SafeValue.error("power_api_error")
            end
            if Utils.isSecret(current) or Utils.isSecret(maximum) then
                return SafeValue.secret("power_secret")
            end
            if type(current) ~= "number" or type(maximum) ~= "number" then
                return SafeValue.missing("power_unavailable")
            end
            return SafeValue.plain({ current = current, maximum = maximum })
        end

        return ResourceAdapter
    end
)

assert(registration.ok, registration.code)
