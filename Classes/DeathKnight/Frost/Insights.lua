local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Frost/Insights.lua")

local registration = Ki.registerModule(
    "Classes.DeathKnight.Frost.Insights",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local Insights = {}

        function Insights.generate(metric, practice, options)
            options = options or {}
            if type(metric) ~= "table" or type(practice) ~= "table" then
                return Result.err("invalid_frost_insight_input")
            end
            if options.gateVerified ~= true then
                return Result.ok({ insight = nil, reason = "review_data_gate_not_verified" })
            end
            if practice.duration < (options.minimumPracticeSeconds or 30) then
                return Result.ok({ insight = nil, reason = "practice_too_short" })
            end
            if type(practice.segments) ~= "table" or #practice.segments < 1 then
                return Result.ok({ insight = nil, reason = "no_valid_segments" })
            end
            if metric.quality.state ~= "complete" or metric.quality.coverageRatio < 0.95 then
                return Result.ok({ insight = nil, reason = "insufficient_coverage" })
            end
            if metric.value < (options.runeCapThresholdSeconds or 5) then
                return Result.ok({ insight = nil, reason = "below_display_threshold" })
            end
            return Result.ok({
                insight = {
                    id = "frost.rune_cap",
                    kind = "observation",
                    severity = "focus",
                    confidence = "high",
                    evidence = {
                        metricKey = metric.key,
                        value = metric.value,
                        coverageRatio = metric.quality.coverageRatio,
                    },
                    messageKey = "FROST_INSIGHT_RUNE_CAP",
                    limitationKeys = { "FROST_LIMITATION_CONTEXT" },
                    practiceGoalID = "frost.resource_flow",
                    algorithmVersion = 1,
                },
            })
        end

        return Insights
    end
)

assert(registration.ok, registration.code)
