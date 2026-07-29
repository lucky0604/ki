local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before UI/Theme/Tokens.lua")

local registration = Ki.registerModule("UI.Theme.Tokens", {}, function()
    return {
        version = 1,
        size = { recommendation = 48, rune = 18, barWidth = 154, barHeight = 8 },
        spacing = { compact = 4, normal = 8, section = 12 },
        font = { small = 11, normal = 13, large = 16 },
        border = { normal = 1, focus = 2 },
        motion = { recommendation = 0.14, panel = 0.18 },
        scale = { minimum = 0.75, maximum = 1.5 },
        safeAreaPadding = 24,
    }
end)

assert(registration.ok, registration.code)
