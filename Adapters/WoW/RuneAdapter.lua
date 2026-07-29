local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Adapters/WoW/RuneAdapter.lua")

local registration = Ki.registerModule(
    "Adapters.WoW.RuneAdapter",
    { "Core.SafeValue", "Adapters.WoW.AdapterUtils" },
    function(dependencies)
        local SafeValue = dependencies["Core.SafeValue"]
        local Utils = dependencies["Adapters.WoW.AdapterUtils"]
        local RuneAdapter = { contractVersion = 1 }

        function RuneAdapter:getRuneStates()
            if type(GetRuneCooldown) ~= "function" then
                return SafeValue.missing("rune_api_unavailable")
            end
            local runes = {}
            for index = 1, 6 do
                local ok, start, duration, ready = pcall(GetRuneCooldown, index)
                if not ok then
                    return SafeValue.error("rune_api_error")
                end
                if Utils.isSecret(start) or Utils.isSecret(duration) or Utils.isSecret(ready) then
                    return SafeValue.secret("rune_secret")
                end
                if
                    type(start) ~= "number"
                    or type(duration) ~= "number"
                    or type(ready) ~= "boolean"
                then
                    return SafeValue.missing("rune_unavailable")
                end
                runes[index] = { start = start, duration = duration, ready = ready }
            end
            return SafeValue.plain(runes)
        end

        return RuneAdapter
    end
)

assert(registration.ok, registration.code)
