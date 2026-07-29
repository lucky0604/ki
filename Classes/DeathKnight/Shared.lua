local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Classes/DeathKnight/Shared.lua")

local registration = Ki.registerModule("Classes.DeathKnight.Shared", {}, function()
    return {
        classID = 6,
        specs = {
            blood = 250,
            frost = 251,
            unholy = 252,
        },
    }
end)

assert(registration.ok, registration.code)
