local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Locales/enUS.lua")

local messages = {
    ADDON_NAME = "ki",
    ERROR_MISSING_TRANSLATION = "Missing translation: {key}",
    ERROR_NOT_IMPLEMENTED = "This feature is not implemented in this build.",
    UI_REVIEW_TITLE = "Practice review",
    UI_REVIEW_POSSIBLE_MEANING = "This may indicate an opportunity to keep resources flowing.",
}

local registration = Ki.registerModule(
    "Locales.enUS",
    { "Locales.Registry" },
    function(dependencies)
        local result = dependencies["Locales.Registry"].register("enUS", messages)
        assert(result.ok, result.code)
        return messages
    end
)

assert(registration.ok, registration.code)
