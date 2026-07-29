local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Simulator/TraceImporter.lua")

local registration = Ki.registerModule(
    "Simulator.TraceImporter",
    { "Core.Result", "Core.SafeValue" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local SafeValue = dependencies["Core.SafeValue"]
        local TraceImporter = {}

        local supported = {
            recommendation_sample = true,
            player_cast_succeeded = true,
            combat_started = true,
            combat_ended = true,
            capability_changed = true,
            resource_access = true,
            rune_access = true,
            binding_changed = true,
        }

        local function increment(report, bucket, rawType, reason)
            local key = reason and (rawType .. ":" .. reason) or rawType
            report[bucket][key] = (report[bucket][key] or 0) + 1
        end

        local function safeFromRaw(raw)
            if raw.quality == "plain" then
                return SafeValue.plain(raw.value)
            elseif raw.value ~= nil then
                return nil
            elseif raw.quality == "secret" then
                return SafeValue.secret(raw.reason)
            elseif raw.quality == "error" then
                return SafeValue.error(raw.reason)
            end
            return SafeValue.missing(raw.reason)
        end

        function TraceImporter.import(rawTrace)
            if
                type(rawTrace) ~= "table"
                or rawTrace.schemaVersion ~= 1
                or type(rawTrace.sourceBuild) ~= "string"
                or type(rawTrace.events) ~= "table"
            then
                return Result.err("invalid_raw_trace")
            end
            local report = {
                sourceTraceSchemaVersion = 1,
                scenarioSchemaVersion = 1,
                imported = {},
                dropped = {},
            }
            local events = {}
            local firstAt = rawTrace.events[1] and rawTrace.events[1].at or 0
            local previousAt = firstAt
            local previousRecommendation = nil

            for index, raw in ipairs(rawTrace.events) do
                if
                    type(raw) ~= "table"
                    or type(raw.type) ~= "string"
                    or not supported[raw.type]
                    or type(raw.at) ~= "number"
                    or raw.at < previousAt
                then
                    return Result.err("invalid_raw_trace_event", { index = index })
                end
                previousAt = raw.at
                local event = nil
                local relativeAt = raw.at - firstAt

                if raw.type == "recommendation_sample" then
                    local recommendation = safeFromRaw(raw)
                    if recommendation == nil then
                        return Result.err("trace_secret_value_leak", { index = index })
                    end
                    local signature = recommendation.kind
                        .. ":"
                        .. tostring(recommendation.value or recommendation.reason)
                    if signature == previousRecommendation then
                        increment(report, "dropped", raw.type, "duplicate")
                    else
                        previousRecommendation = signature
                        event = {
                            at = relativeAt,
                            type = "RECOMMENDATION_CHANGED",
                            recommendation = recommendation,
                        }
                    end
                elseif raw.type == "player_cast_succeeded" then
                    if type(raw.spellID) == "number" and raw.unit == "player" then
                        event = {
                            at = relativeAt,
                            type = "PLAYER_CAST_SUCCEEDED",
                            spellID = raw.spellID,
                            normalization = raw.normalization,
                        }
                    else
                        increment(report, "dropped", raw.type, "not_plain_player_cast")
                    end
                elseif raw.type == "combat_started" then
                    event = { at = relativeAt, type = "COMBAT_STARTED" }
                elseif raw.type == "combat_ended" then
                    event = { at = relativeAt, type = "COMBAT_ENDED" }
                elseif raw.type == "capability_changed" then
                    event = {
                        at = relativeAt,
                        type = "CAPABILITIES_CHANGED",
                        capabilitySet = raw.capabilitySet or {},
                    }
                elseif raw.type == "resource_access" then
                    event = {
                        at = relativeAt,
                        type = "RESOURCE_OBSERVED",
                        quality = raw.quality == "plain" and "complete" or "unavailable",
                        value = raw.quality == "plain" and raw.value or nil,
                        reason = raw.quality ~= "plain" and raw.reason or nil,
                    }
                elseif raw.type == "rune_access" then
                    event = {
                        at = relativeAt,
                        type = "RUNES_OBSERVED",
                        quality = raw.quality == "plain" and "complete" or "unavailable",
                        runes = raw.quality == "plain" and raw.runes or nil,
                        reason = raw.quality ~= "plain" and raw.reason or nil,
                    }
                elseif raw.type == "binding_changed" then
                    increment(report, "dropped", raw.type, "diagnostic_only")
                end

                if event ~= nil then
                    events[#events + 1] = event
                    increment(report, "imported", raw.type)
                end
            end

            return Result.ok({
                scenario = {
                    schemaVersion = 1,
                    name = rawTrace.name or "imported_trace",
                    source = "client_trace",
                    sourceBuild = rawTrace.sourceBuild,
                    config = rawTrace.config or {},
                    events = events,
                    expected = {},
                },
                report = report,
            })
        end

        return TraceImporter
    end
)

assert(registration.ok, registration.code)
