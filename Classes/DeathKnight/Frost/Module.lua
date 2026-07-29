local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Frost/Module.lua")

local registration = Ki.registerModule("Classes.DeathKnight.Frost.Module", {
    "Classes.DeathKnight.Shared",
    "Classes.DeathKnight.Frost.SpellCatalog",
    "Classes.DeathKnight.Frost.Curriculum",
    "Classes.DeathKnight.Frost.Metrics",
    "Classes.DeathKnight.Frost.Insights",
    "Classes.DeathKnight.Frost.Goals",
}, function(dependencies)
    return {
        specID = dependencies["Classes.DeathKnight.Shared"].specs.frost,
        catalog = dependencies["Classes.DeathKnight.Frost.SpellCatalog"],
        curriculum = dependencies["Classes.DeathKnight.Frost.Curriculum"],
        metrics = dependencies["Classes.DeathKnight.Frost.Metrics"],
        insights = dependencies["Classes.DeathKnight.Frost.Insights"],
        goals = dependencies["Classes.DeathKnight.Frost.Goals"],
        reviewDataGate = "unverified",
    }
end)

assert(registration.ok, registration.code)
