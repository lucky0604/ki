local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Adapters/WoW/BindingAdapter.lua")

local registration = Ki.registerModule(
    "Adapters.WoW.BindingAdapter",
    { "Core.SafeValue", "Adapters.WoW.AdapterUtils" },
    function(dependencies)
        local SafeValue = dependencies["Core.SafeValue"]
        local Utils = dependencies["Adapters.WoW.AdapterUtils"]
        local BindingAdapter = { contractVersion = 1 }

        function BindingAdapter:get(command)
            if type(command) ~= "string" or command == "" then
                return SafeValue.error("invalid_binding_command")
            end
            if type(GetBindingKey) ~= "function" then
                return SafeValue.missing("binding_api_unavailable")
            end
            local ok, primary, secondary = pcall(GetBindingKey, command)
            if not ok then
                return SafeValue.error("binding_api_error")
            end
            if Utils.isSecret(primary) or Utils.isSecret(secondary) then
                return SafeValue.secret("binding_secret")
            end
            if primary == nil then
                return SafeValue.plain({ state = "unbound", keys = {} })
            end
            local keys = { primary }
            if secondary ~= nil then
                keys[#keys + 1] = secondary
            end
            return SafeValue.plain({
                state = #keys > 1 and "multiple" or "bound",
                keys = keys,
            })
        end

        return BindingAdapter
    end
)

assert(registration.ok, registration.code)
