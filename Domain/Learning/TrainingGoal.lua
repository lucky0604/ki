local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Domain/Learning/TrainingGoal.lua")

local registration = Ki.registerModule(
    "Domain.Learning.TrainingGoal",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local TrainingGoal = {}

        local function copyParameters(parameters)
            local copy = {}
            for key, value in pairs(parameters or {}) do
                if
                    type(value) ~= "string"
                    and type(value) ~= "number"
                    and type(value) ~= "boolean"
                then
                    return nil
                end
                copy[key] = value
            end
            return copy
        end

        function TrainingGoal.create(definition)
            if
                type(definition) ~= "table"
                or type(definition.id) ~= "string"
                or definition.id == ""
                or type(definition.kind) ~= "string"
                or type(definition.messageKey) ~= "string"
                or not definition.messageKey:match("^[A-Z][A-Z0-9_]+$")
                or type(definition.curriculumVersion) ~= "number"
            then
                return Result.err("invalid_training_goal")
            end
            local parameters = copyParameters(definition.parameterValues)
            if parameters == nil then
                return Result.err("invalid_training_goal_parameters")
            end
            return Result.ok({
                id = definition.id,
                kind = definition.kind,
                messageKey = definition.messageKey,
                parameterValues = parameters,
                sourceInsightID = definition.sourceInsightID,
                curriculumVersion = definition.curriculumVersion,
            })
        end

        function TrainingGoal.newLifecycle()
            local active = nil
            local completed = {}
            local lifecycle = {}

            function lifecycle:activate(definition)
                local goal = TrainingGoal.create(definition)
                if not goal.ok then
                    return goal
                end
                active = goal.value
                return Result.ok(active)
            end

            function lifecycle:complete(goalID)
                if active == nil or active.id ~= goalID then
                    return Result.err("training_goal_not_active")
                end
                completed[#completed + 1] = active.id
                local finished = active
                active = nil
                return Result.ok(finished)
            end

            function lifecycle:clear()
                active = nil
                return Result.ok(true)
            end

            function lifecycle:active()
                return active
            end

            function lifecycle:snapshot()
                local history = {}
                for index, goalID in ipairs(completed) do
                    history[index] = goalID
                end
                return { active = active, completed = history }
            end

            return lifecycle
        end

        return TrainingGoal
    end
)

assert(registration.ok, registration.code)
