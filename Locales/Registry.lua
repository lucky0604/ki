local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Locales/Registry.lua")

local function placeholderSet(message)
    local placeholders = {}
    for name in string.gmatch(message, "{([%a_][%w_]*)}") do
        placeholders[name] = true
    end
    return placeholders
end

local function sameSet(left, right)
    for key in pairs(left) do
        if not right[key] then
            return false
        end
    end
    for key in pairs(right) do
        if not left[key] then
            return false
        end
    end
    return true
end

local registration = Ki.registerModule("Locales.Registry", {}, function()
    local locales = {}

    local registry = {}

    function registry.register(locale, messages)
        if type(locale) ~= "string" or locale == "" then
            return { ok = false, code = "invalid_locale" }
        end
        if locales[locale] ~= nil then
            return { ok = false, code = "duplicate_locale", details = { locale = locale } }
        end
        if type(messages) ~= "table" then
            return { ok = false, code = "invalid_locale_messages", details = { locale = locale } }
        end

        local copy = {}
        for key, message in pairs(messages) do
            if type(key) ~= "string" or type(message) ~= "string" then
                return {
                    ok = false,
                    code = "invalid_locale_entry",
                    details = { locale = locale },
                }
            end
            copy[key] = message
        end
        locales[locale] = copy
        return { ok = true, value = locale }
    end

    function registry.extend(locale, namespace, messages)
        if
            type(locale) ~= "string"
            or type(namespace) ~= "string"
            or namespace == ""
            or type(messages) ~= "table"
        then
            return { ok = false, code = "invalid_locale_extension" }
        end
        local selected = locales[locale]
        if selected == nil then
            return { ok = false, code = "locale_not_registered", details = { locale = locale } }
        end
        for key, message in pairs(messages) do
            if
                type(key) ~= "string"
                or type(message) ~= "string"
                or not key:match("^" .. namespace .. "_")
            then
                return {
                    ok = false,
                    code = "invalid_locale_extension_entry",
                    details = { locale = locale, key = key },
                }
            end
            if selected[key] ~= nil then
                return {
                    ok = false,
                    code = "duplicate_locale_key",
                    details = { locale = locale, key = key },
                }
            end
        end
        for key, message in pairs(messages) do
            selected[key] = message
        end
        return { ok = true, value = namespace }
    end

    function registry.validate()
        local baseline = locales.enUS
        if baseline == nil then
            return { ok = false, code = "missing_baseline_locale" }
        end

        for locale, messages in pairs(locales) do
            for key, baselineMessage in pairs(baseline) do
                local translated = messages[key]
                if translated == nil then
                    return {
                        ok = false,
                        code = "missing_locale_key",
                        details = { locale = locale, key = key },
                    }
                end
                if not sameSet(placeholderSet(baselineMessage), placeholderSet(translated)) then
                    return {
                        ok = false,
                        code = "locale_placeholder_mismatch",
                        details = { locale = locale, key = key },
                    }
                end
            end
            for key in pairs(messages) do
                if baseline[key] == nil then
                    return {
                        ok = false,
                        code = "unexpected_locale_key",
                        details = { locale = locale, key = key },
                    }
                end
            end
        end

        return { ok = true, value = true }
    end

    function registry.translate(locale, key, parameters)
        local selected = locales[locale] or locales.enUS
        local message = selected and selected[key] or nil
        if message == nil and locales.enUS ~= nil then
            message = locales.enUS[key]
        end
        if message == nil then
            return {
                ok = false,
                code = "missing_translation",
                details = { locale = locale, key = key },
            }
        end

        parameters = parameters or {}
        local missingParameter
        local rendered = string.gsub(message, "{([%a_][%w_]*)}", function(name)
            local value = parameters[name]
            if value == nil then
                missingParameter = name
                return "{" .. name .. "}"
            end
            return tostring(value)
        end)

        if missingParameter ~= nil then
            return {
                ok = false,
                code = "missing_translation_parameter",
                details = { key = key, parameter = missingParameter },
            }
        end

        return { ok = true, value = rendered }
    end

    function registry.reset()
        locales = {}
    end

    return registry
end)

assert(registration.ok, registration.code)
