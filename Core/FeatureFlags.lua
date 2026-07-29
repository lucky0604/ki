local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Core/FeatureFlags.lua")

local DEFAULTS = {
    automaticRescue = false,
    recommendationMatch = false,
    recommendationResponseTime = false,
    runicPowerMetric = false,
    runeCapMetric = false,
}

local registration = Ki.registerModule("Core.FeatureFlags", {}, function()
    local flags = {}
    for key, value in pairs(DEFAULTS) do
        flags[key] = value
    end

    return {
        get = function(key)
            if flags[key] == nil then
                return {
                    ok = false,
                    code = "unknown_feature_flag",
                    details = { key = key },
                }
            end
            return { ok = true, value = flags[key] }
        end,
        snapshot = function()
            local copy = {}
            for key, value in pairs(flags) do
                copy[key] = value
            end
            return copy
        end,
    }
end)

assert(registration.ok, registration.code)
