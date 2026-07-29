local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Adapters/WoW/Runtime.lua")

local registration = Ki.registerModule("Adapters.WoW.Runtime", {
    "Core.Result",
    "Core.EventBus",
    "Core.SafeValue",
    "Domain.Guidance.GuidanceService",
    "Domain.Sessions.PracticeSessionManager",
    "Adapters.WoW.ClockAdapter",
    "Adapters.WoW.CapabilityProbe",
    "Adapters.WoW.SavedVariablesAdapter",
    "Classes.DeathKnight.Frost.Module",
    "Presentation.HudPresenter",
    "Presentation.ReviewPresenter",
    "Presentation.OnboardingPresenter",
}, function(dependencies)
    local Result = dependencies["Core.Result"]
    local EventBus = dependencies["Core.EventBus"]
    local GuidanceService = dependencies["Domain.Guidance.GuidanceService"]
    local PracticeSessionManager = dependencies["Domain.Sessions.PracticeSessionManager"]
    local Clock = dependencies["Adapters.WoW.ClockAdapter"]
    local CapabilityProbe = dependencies["Adapters.WoW.CapabilityProbe"]
    local SavedVariables = dependencies["Adapters.WoW.SavedVariablesAdapter"]

    local guidance = assert(GuidanceService.new({ mode = "full", available = false }).value)
    local sessions = assert(PracticeSessionManager.new().value)
    local bus = EventBus.new()
    local runtime = { contractVersion = 1 }

    bus:subscribe("CAPABILITIES_CHANGED", function(payload)
        guidance:setAvailability(payload.capabilitySet.assistedCombat == "available", payload.at)
    end)
    bus:subscribe("RECOMMENDATION_CHANGED", function(payload)
        guidance:observe(payload.recommendation, payload.at)
    end)
    bus:subscribe("RESCUE_REQUESTED", function(payload)
        guidance:requestRescue(payload.at, payload.source)
    end)
    bus:subscribe("CLOCK_TICK", function(payload)
        guidance:tick(payload.at)
        sessions:tick(payload.at)
    end)
    bus:subscribe("PRACTICE_START_REQUESTED", function(payload)
        sessions:start(payload.at, payload.source)
    end)
    bus:subscribe("PRACTICE_STOP_REQUESTED", function(payload)
        sessions:stop(payload.at, payload.reason)
    end)
    bus:subscribe("COMBAT_STARTED", function(payload)
        sessions:onCombatStarted(payload.at)
    end)
    bus:subscribe("COMBAT_ENDED", function(payload)
        sessions:onCombatEnded(payload.at)
    end)
    bus:subscribe("RELOAD_PENDING", function(payload)
        sessions:abort(payload.at, "reload")
        SavedVariables:flushToGlobals()
    end)
    bus:subscribe("SPECIALIZATION_CHANGED", function(payload)
        sessions:abort(payload.at, "specialization_changed")
    end)

    function runtime:start()
        local initialized = SavedVariables:initialize()
        if not initialized.ok then
            return initialized
        end
        local at = Clock:now()
        local capabilities = CapabilityProbe:probe(at, "startup")
        if not capabilities.ok then
            return capabilities
        end
        bus:dispatch("CAPABILITIES_CHANGED", {
            at = at,
            capabilitySet = capabilities.value,
        })
        bus:dispatch("APP_READY", { at = at })
        return Result.ok(self:status())
    end

    function runtime:dispatch(eventType, payload)
        return bus:dispatch(eventType, payload)
    end

    function runtime:status()
        return {
            source = "runtime",
            guidance = guidance:snapshot(),
            practice = sessions:snapshot(),
            diagnostics = bus:getDiagnostics(),
            reviewDataGate = dependencies["Classes.DeathKnight.Frost.Module"].reviewDataGate,
        }
    end

    function runtime:command(command)
        if type(command) ~= "string" then
            return Result.err("invalid_command")
        end
        local action, argument = command:match("^%s*(%S+)%s*(.-)%s*$")
        local at = Clock:now()
        if action == "" or action == "status" then
            return Result.ok(self:status())
        elseif action == "rescue" then
            return bus:dispatch("RESCUE_REQUESTED", { at = at, source = "user" })
        elseif action == "practice" and argument == "start" then
            return bus:dispatch("PRACTICE_START_REQUESTED", { at = at, source = "user" })
        elseif action == "practice" and argument == "stop" then
            return bus:dispatch("PRACTICE_STOP_REQUESTED", { at = at, reason = "user" })
        elseif action == "simulate" then
            return Result.err("development_command_unavailable")
        end
        return Result.err("unknown_command", { action = action })
    end

    runtime:start()
    return runtime
end)

assert(registration.ok, registration.code)

local booted = Ki.boot({ source = "addon" })
assert(booted.ok, booted.code)
