local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Core/EventTypes.lua")

local registration = Ki.registerModule(
    "Core.EventTypes",
    { "Core.Result", "Core.SafeValue" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local SafeValue = dependencies["Core.SafeValue"]
        local EventTypes = { version = 1 }

        local definitions = {
            APP_READY = { at = "number" },
            CAPABILITIES_CHANGED = { at = "number", capabilitySet = "table" },
            RECOMMENDATION_CHANGED = { at = "number", recommendation = "safe" },
            RESCUE_REQUESTED = { at = "number", source = "string" },
            PRACTICE_START_REQUESTED = { at = "number", source = "string" },
            PRACTICE_STOP_REQUESTED = { at = "number", reason = "string" },
            COMBAT_STARTED = { at = "number" },
            COMBAT_ENDED = { at = "number" },
            PLAYER_CAST_SUCCEEDED = { at = "number", spellID = "number", normalization = "string?" },
            RESOURCE_OBSERVED = {
                at = "number",
                quality = "string",
                value = "number?",
                reason = "string?",
            },
            RUNES_OBSERVED = {
                at = "number",
                quality = "string",
                runes = "table?",
                reason = "string?",
            },
            SPECIALIZATION_CHANGED = { at = "number", specID = "number?" },
            RELOAD_PENDING = { at = "number" },
            CLOCK_TICK = { at = "number" },
        }

        local function matches(value, expected)
            local optional = expected:sub(-1) == "?"
            local base = optional and expected:sub(1, -2) or expected
            if value == nil then
                return optional
            end
            if base == "safe" then
                return SafeValue.is(value)
            end
            return type(value) == base
        end

        function EventTypes.isKnown(eventType)
            return definitions[eventType] ~= nil
        end

        function EventTypes.validate(eventType, payload)
            local definition = definitions[eventType]
            if definition == nil then
                return Result.err("unknown_event_type", { eventType = eventType })
            end
            if type(payload) ~= "table" then
                return Result.err("invalid_event_payload", { eventType = eventType })
            end

            for field, expected in pairs(definition) do
                if not matches(payload[field], expected) then
                    return Result.err("invalid_event_field", {
                        eventType = eventType,
                        field = field,
                        expected = expected,
                    })
                end
            end
            if type(payload.at) == "number" and payload.at < 0 then
                return Result.err("invalid_event_time", { eventType = eventType })
            end
            return Result.ok(payload)
        end

        function EventTypes.list()
            local names = {}
            for name in pairs(definitions) do
                names[#names + 1] = name
            end
            table.sort(names)
            return names
        end

        return EventTypes
    end
)

assert(registration.ok, registration.code)
