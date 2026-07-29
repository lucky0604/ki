local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Simulator/ScenarioRunner.lua")

local registration = Ki.registerModule("Simulator.ScenarioRunner", {
    "Core.Result",
    "Core.SafeValue",
    "Simulator.FakeClock",
    "Simulator.ScenarioValidator",
    "Simulator.SnapshotSerializer",
    "Simulator.FailureReporter",
    "Domain.Guidance.GuidanceService",
    "Domain.Sessions.PracticeSessionManager",
    "Adapters.Fake.MemoryStore",
}, function(dependencies)
    local Result = dependencies["Core.Result"]
    local FakeClock = dependencies["Simulator.FakeClock"]
    local Validator = dependencies["Simulator.ScenarioValidator"]
    local Serializer = dependencies["Simulator.SnapshotSerializer"]
    local FailureReporter = dependencies["Simulator.FailureReporter"]
    local GuidanceService = dependencies["Domain.Guidance.GuidanceService"]
    local PracticeSessionManager = dependencies["Domain.Sessions.PracticeSessionManager"]
    local MemoryStore = dependencies["Adapters.Fake.MemoryStore"]
    local ScenarioRunner = {}

    local function dispatch(world, event)
        if event.type == "RECOMMENDATION_CHANGED" then
            return world.guidance:observe(event.recommendation, event.at)
        elseif event.type == "RESCUE_REQUESTED" then
            return world.guidance:requestRescue(event.at, event.source)
        elseif event.type == "CLOCK_TICK" then
            world.sessions:tick(event.at)
            return world.guidance:tick(event.at)
        elseif event.type == "CAPABILITIES_CHANGED" then
            return world.guidance:setAvailability(
                event.capabilitySet.assistedCombat == "available",
                event.at
            )
        elseif event.type == "PRACTICE_START_REQUESTED" then
            return world.sessions:start(event.at, event.source)
        elseif event.type == "PRACTICE_STOP_REQUESTED" then
            return world.sessions:stop(event.at, event.reason)
        elseif event.type == "COMBAT_STARTED" then
            return world.sessions:onCombatStarted(event.at)
        elseif event.type == "COMBAT_ENDED" then
            return world.sessions:onCombatEnded(event.at)
        elseif event.type == "RELOAD_PENDING" then
            return world.sessions:abort(event.at, "reload")
        elseif event.type == "SPECIALIZATION_CHANGED" then
            return world.sessions:abort(event.at, "specialization_changed")
        end
        return Result.ok(true)
    end

    function ScenarioRunner.run(scenario)
        local valid = Validator.validate(scenario)
        if not valid.ok then
            return valid
        end
        local clockResult = FakeClock.new(0)
        local guidanceResult = GuidanceService.new({
            mode = scenario.config.mode or "full",
            delaySeconds = scenario.config.delay or 0.5,
            available = scenario.config.assistedCombatAvailable ~= false,
        })
        local sessionsResult = PracticeSessionManager.new({
            graceSeconds = scenario.config.graceSeconds,
            minimumSegmentSeconds = scenario.config.minimumSegmentSeconds,
        })
        if not clockResult.ok or not guidanceResult.ok or not sessionsResult.ok then
            return Result.err("scenario_world_creation_failed")
        end
        local world = {
            clock = clockResult.value,
            guidance = guidanceResult.value,
            sessions = sessionsResult.value,
            store = MemoryStore.new(),
        }

        for index, event in ipairs(scenario.events) do
            local advanced = world.clock:advanceTo(event.at)
            if not advanced.ok then
                return Result.err(
                    "scenario_clock_failed",
                    FailureReporter.create({
                        scenario = scenario.name,
                        source = scenario.source,
                        events = scenario.events,
                        eventIndex = index,
                        clock = world.clock:now(),
                        code = advanced.code,
                    })
                )
            end
            local handled = dispatch(world, event)
            if not handled.ok then
                return Result.err(
                    "scenario_event_failed",
                    FailureReporter.create({
                        scenario = scenario.name,
                        source = scenario.source,
                        events = scenario.events,
                        eventIndex = index,
                        clock = world.clock:now(),
                        code = handled.code,
                    })
                )
            end
        end

        local actual = {
            finalState = {
                guidance = world.guidance:snapshot(),
                practice = world.sessions:snapshot(),
                clock = world.clock:now(),
            },
            errors = {},
            source = "simulation",
        }
        local expectedState = scenario.expected.finalState
        if expectedState ~= nil then
            local difference = Serializer.firstDifference(expectedState, actual.finalState)
            if difference ~= nil then
                return Result.err(
                    "scenario_assertion_failed",
                    FailureReporter.create({
                        scenario = scenario.name,
                        source = scenario.source,
                        sourceBuild = scenario.sourceBuild,
                        events = scenario.events,
                        eventIndex = #scenario.events,
                        clock = world.clock:now(),
                        code = "snapshot_mismatch",
                        firstDifference = difference,
                        seed = scenario.seed,
                    })
                )
            end
        end
        local serialized = Serializer.serialize(actual)
        if not serialized.ok then
            return serialized
        end
        actual.snapshot = serialized.value
        return Result.ok(actual)
    end

    return ScenarioRunner
end)

assert(registration.ok, registration.code)
