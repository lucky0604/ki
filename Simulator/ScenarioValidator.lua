local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Simulator/ScenarioValidator.lua")

local registration = Ki.registerModule(
    "Simulator.ScenarioValidator",
    { "Core.Result", "Core.EventTypes", "Simulator.ScenarioSchema" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local EventTypes = dependencies["Core.EventTypes"]
        local Schema = dependencies["Simulator.ScenarioSchema"]
        local ScenarioValidator = {}

        local function rejectUnknownFields(value, allowlist, code)
            for key in pairs(value) do
                if not allowlist[key] then
                    return Result.err(code, { field = key })
                end
            end
            return Result.ok(true)
        end

        function ScenarioValidator.validate(scenario)
            if type(scenario) ~= "table" then
                return Result.err("invalid_scenario")
            end
            local known =
                rejectUnknownFields(scenario, Schema.topLevelFields, "unknown_scenario_field")
            if not known.ok then
                return known
            end
            if scenario.schemaVersion ~= Schema.version then
                return Result.err("unsupported_scenario_schema")
            end
            if
                type(scenario.name) ~= "string"
                or scenario.name == ""
                or not Schema.sources[scenario.source]
                or type(scenario.config) ~= "table"
                or type(scenario.events) ~= "table"
                or type(scenario.expected) ~= "table"
            then
                return Result.err("invalid_scenario_metadata")
            end
            if
                scenario.source == "client_trace"
                and (type(scenario.sourceBuild) ~= "string" or scenario.sourceBuild == "")
            then
                return Result.err("missing_scenario_source_build")
            end

            local previousAt = -1
            for index, event in ipairs(scenario.events) do
                if type(event) ~= "table" then
                    return Result.err("invalid_scenario_event", { index = index })
                end
                local eventFields =
                    rejectUnknownFields(event, Schema.eventFields, "unknown_scenario_event_field")
                if not eventFields.ok then
                    eventFields.details.index = index
                    return eventFields
                end
                if type(event.at) ~= "number" or event.at < previousAt then
                    return Result.err("scenario_time_not_monotonic", { index = index })
                end
                if not EventTypes.isKnown(event.type) then
                    return Result.err(
                        "unknown_event_type",
                        { index = index, eventType = event.type }
                    )
                end
                local payload = {}
                for key, value in pairs(event) do
                    if key ~= "type" then
                        payload[key] = value
                    end
                end
                local validPayload = EventTypes.validate(event.type, payload)
                if not validPayload.ok then
                    return Result.err("invalid_scenario_event_payload", {
                        index = index,
                        reason = validPayload.code,
                    })
                end
                previousAt = event.at
            end
            return Result.ok(scenario)
        end

        return ScenarioValidator
    end
)

assert(registration.ok, registration.code)
