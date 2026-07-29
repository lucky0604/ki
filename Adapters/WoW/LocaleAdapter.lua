local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Adapters/WoW/LocaleAdapter.lua")

local registration = Ki.registerModule(
    "Adapters.WoW.LocaleAdapter",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local LocaleAdapter = { contractVersion = 1 }
        local supported = { enUS = true, zhCN = true }

        function LocaleAdapter:get()
            if type(GetLocale) ~= "function" then
                return Result.ok("enUS")
            end
            local ok, locale = pcall(GetLocale)
            if not ok or type(locale) ~= "string" then
                return Result.ok("enUS")
            end
            return Result.ok(supported[locale] and locale or "enUS")
        end

        return LocaleAdapter
    end
)

assert(registration.ok, registration.code)
