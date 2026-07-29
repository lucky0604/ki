local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before UI/Theme/Frost.lua")

local registration = Ki.registerModule(
    "UI.Theme.Frost",
    { "UI.Theme.Tokens" },
    function(dependencies)
        return {
            tokens = dependencies["UI.Theme.Tokens"],
            colors = {
                background = { 0.03, 0.08, 0.12, 0.92 },
                primary = { 0.35, 0.78, 1, 1 },
                text = { 0.94, 0.98, 1, 1 },
                unavailable = { 0.55, 0.6, 0.64, 1 },
                focus = { 1, 0.8, 0.25, 1 },
            },
            highContrast = {
                background = { 0, 0, 0, 1 },
                primary = { 0.25, 0.85, 1, 1 },
                text = { 1, 1, 1, 1 },
                unavailable = { 0.75, 0.75, 0.75, 1 },
                focus = { 1, 0.9, 0, 1 },
            },
        }
    end
)

assert(registration.ok, registration.code)
