local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Adapters/WoW/AdapterUtils.lua")

local registration = Ki.registerModule(
    "Adapters.WoW.AdapterUtils",
    { "Core.SafeValue" },
    function(dependencies)
        local SafeValue = dependencies["Core.SafeValue"]
        local AdapterUtils = {}

        function AdapterUtils.isSecret(value)
            local checker = rawget(_G, "issecretvalue")
            if type(checker) == "function" then
                local ok, secret = pcall(checker, value)
                if not ok or secret then
                    return true
                end
            end
            local tableChecker = rawget(_G, "issecrettable")
            if type(value) == "table" and type(tableChecker) == "function" then
                local ok, secret = pcall(tableChecker, value)
                if not ok or secret then
                    return true
                end
            end
            return false
        end

        function AdapterUtils.read(callback, missingReason)
            if type(callback) ~= "function" then
                return SafeValue.error("invalid_adapter_callback")
            end
            local ok, value = pcall(callback)
            if not ok then
                return SafeValue.error("wow_api_error")
            end
            if value == nil then
                return SafeValue.missing(missingReason or "wow_api_returned_nil")
            end
            if AdapterUtils.isSecret(value) then
                return SafeValue.secret("wow_secret_value")
            end
            return SafeValue.plain(value)
        end

        return AdapterUtils
    end
)

assert(registration.ok, registration.code)
