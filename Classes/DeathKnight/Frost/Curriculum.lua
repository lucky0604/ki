local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Frost/Curriculum.lua")

local registration = Ki.registerModule("Classes.DeathKnight.Frost.Curriculum", {}, function()
    return {
        version = 1,
        course = {
            id = "frost.resources.basics",
            curriculumVersion = 1,
            verifiedBuild = nil,
            titleKey = "FROST_COURSE_RESOURCES_TITLE",
            sections = {
                "FROST_COURSE_RUNES",
                "FROST_COURSE_RUNIC_POWER",
                "FROST_COURSE_IDLE_RESOURCES",
                "FROST_COURSE_HUD",
            },
            completionRule = "user_acknowledged",
        },
        cards = {
            {
                id = "frost.card.obliterate",
                spellKey = "obliterate",
                bodyKey = "FROST_CARD_OBLITERATE",
            },
            {
                id = "frost.card.frost_strike",
                spellKey = "frost_strike",
                bodyKey = "FROST_CARD_FROST_STRIKE",
            },
            {
                id = "frost.card.remorseless_winter",
                spellKey = "remorseless_winter",
                bodyKey = "FROST_CARD_REMORSELESS_WINTER",
            },
        },
        guidanceCard = {
            id = "frost.card.guidance_delay",
            bodyKey = "FROST_CARD_GUIDANCE_DELAY",
        },
    }
end)

assert(registration.ok, registration.code)
