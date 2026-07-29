local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Simulator/ScenarioSchema.lua")

local registration = Ki.registerModule("Simulator.ScenarioSchema", {}, function()
    return {
        version = 1,
        topLevelFields = {
            schemaVersion = true,
            name = true,
            source = true,
            sourceBuild = true,
            seed = true,
            tags = true,
            config = true,
            events = true,
            expected = true,
        },
        eventFields = {
            at = true,
            type = true,
            recommendation = true,
            source = true,
            reason = true,
            spellID = true,
            normalization = true,
            quality = true,
            value = true,
            runes = true,
            capabilitySet = true,
            specID = true,
        },
        sources = {
            synthetic = true,
            client_trace = true,
        },
    }
end)

assert(registration.ok, registration.code)
