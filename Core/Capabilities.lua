local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Core/Capabilities.lua")

local registration = Ki.registerModule(
    "Core.Capabilities",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local Capabilities = {}

        local capabilityKeys = {
            "assistedCombat",
            "durationObject",
            "playerPower",
            "runeState",
            "playerCastEvents",
            "spellInfo",
            "keybindLookup",
        }
        local validStates = {
            available = true,
            partial = true,
            unavailable = true,
            unknown = true,
        }

        function Capabilities.normalize(input)
            if type(input) ~= "table" then
                return Result.err("invalid_capability_set")
            end
            local normalized = {
                epoch = input.epoch or 0,
                observedAt = input.observedAt or 0,
                contextKey = input.contextKey or "unknown",
                clientBuild = input.clientBuild,
                interfaceVersion = input.interfaceVersion,
            }
            if
                type(normalized.epoch) ~= "number"
                or type(normalized.observedAt) ~= "number"
                or type(normalized.contextKey) ~= "string"
            then
                return Result.err("invalid_capability_metadata")
            end
            for _, key in ipairs(capabilityKeys) do
                local state = input[key] or "unknown"
                if not validStates[state] then
                    return Result.err("invalid_capability_state", { key = key, state = state })
                end
                normalized[key] = state
            end
            return Result.ok(normalized)
        end

        function Capabilities.keys()
            local copy = {}
            for index, key in ipairs(capabilityKeys) do
                copy[index] = key
            end
            return copy
        end

        return Capabilities
    end
)

assert(registration.ok, registration.code)
