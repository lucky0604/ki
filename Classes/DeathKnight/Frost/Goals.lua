local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Frost/Goals.lua")

local registration = Ki.registerModule(
    "Classes.DeathKnight.Frost.Goals",
    { "Core.Result", "Domain.Learning.TrainingGoal" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local TrainingGoal = dependencies["Domain.Learning.TrainingGoal"]
        local Goals = {}

        local catalog = {
            ["frost.resource_flow"] = {
                id = "frost.resource_flow",
                kind = "practice",
                messageKey = "FROST_GOAL_RESOURCE_FLOW",
                parameterValues = {},
                sourceInsightID = "frost.rune_cap",
                curriculumVersion = 1,
            },
            ["frost.practice_basics"] = {
                id = "frost.practice_basics",
                kind = "practice",
                messageKey = "FROST_GOAL_PRACTICE_BASICS",
                parameterValues = {},
                curriculumVersion = 1,
            },
        }

        function Goals.get(goalID)
            local definition = catalog[goalID]
            if definition == nil then
                return Result.err("unknown_frost_goal", { goalID = goalID })
            end
            return TrainingGoal.create(definition)
        end

        function Goals.select(insight, allowFallback)
            if insight ~= nil and insight.practiceGoalID ~= nil then
                return Goals.get(insight.practiceGoalID)
            end
            if allowFallback then
                return Goals.get("frost.practice_basics")
            end
            return Result.ok(nil)
        end

        return Goals
    end
)

assert(registration.ok, registration.code)
