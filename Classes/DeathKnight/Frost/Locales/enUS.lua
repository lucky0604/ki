local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Frost Locales/enUS.lua")

local messages = {
    FROST_INSIGHT_RUNE_CAP = "This practice recorded {seconds} seconds with all runes ready.",
    FROST_LIMITATION_CONTEXT = "ki cannot determine encounter movement or whether holding resources was intentional.",
    FROST_GOAL_RESOURCE_FLOW = "In the next practice, observe when all six runes remain ready.",
    FROST_GOAL_PRACTICE_BASICS = "Complete one manual Frost practice and review the factual timeline.",
    FROST_COURSE_RESOURCES_TITLE = "Frost resource basics",
    FROST_COURSE_RUNES = "Runes are spent by several core abilities and recharge over time.",
    FROST_COURSE_RUNIC_POWER = "Spending runes generally produces runic power for other abilities.",
    FROST_COURSE_IDLE_RESOURCES = "Long idle resource periods are observations, not automatic judgments.",
    FROST_COURSE_HUD = "The HUD displays observed resources and official guidance when available.",
    FROST_CARD_OBLITERATE = "Obliterate spends runes. Availability and priority still depend on game context.",
    FROST_CARD_FROST_STRIKE = "Frost Strike spends runic power. ki does not calculate an optimal rotation.",
    FROST_CARD_REMORSELESS_WINTER = "Remorseless Winter is a representative damage ability; "
        .. "official guidance is not a full buff plan.",
    FROST_CARD_GUIDANCE_DELAY = "Delayed mode changes only when guidance appears. "
        .. "ki never changes this setting automatically.",
}

local registration = Ki.registerModule(
    "Classes.DeathKnight.Frost.Locales.enUS",
    { "Locales.enUS", "Locales.Registry" },
    function(dependencies)
        local result = dependencies["Locales.Registry"].extend("enUS", "FROST", messages)
        assert(result.ok, result.code)
        return messages
    end
)

assert(registration.ok, registration.code)
