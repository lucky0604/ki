local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Domain/Guidance/GuidanceService.lua")

local registration = Ki.registerModule("Domain.Guidance.GuidanceService", {
    "Core.Result",
    "Core.SafeValue",
    "Domain.Guidance.DelayPolicy",
    "Domain.Guidance.GuidanceHistory",
}, function(dependencies)
    local Result = dependencies["Core.Result"]
    local SafeValue = dependencies["Core.SafeValue"]
    local DelayPolicy = dependencies["Domain.Guidance.DelayPolicy"]
    local GuidanceHistory = dependencies["Domain.Guidance.GuidanceHistory"]
    local GuidanceService = {}

    local validModes = {
        full = true,
        delayed = true,
        review_only = true,
    }

    function GuidanceService.new(options)
        options = options or {}
        local mode = options.mode or "full"
        if not validModes[mode] then
            return Result.err("unsupported_guidance_mode", { mode = mode })
        end
        local policyResult = DelayPolicy.new(options.delaySeconds or 0.5)
        if not policyResult.ok then
            return policyResult
        end
        local historyResult = GuidanceHistory.new(options.historyLimit)
        if not historyResult.ok then
            return historyResult
        end

        local policy = policyResult.value
        local history = historyResult.value
        local available = options.available ~= false
        local state = (mode == "review_only" or not available) and "disabled" or "waiting"
        local candidateSpellID = nil
        local candidateSince = nil
        local visibleSince = nil
        local reason = mode == "review_only" and "review_only"
            or (not available and "api_unavailable" or "awaiting_recommendation")
        local lastAt = 0
        local service = {}

        local function record(at)
            history:append({
                at = at,
                state = state,
                spellID = candidateSpellID,
                reason = reason,
            })
        end

        local function setState(nextState, at, nextReason)
            state = nextState
            reason = nextReason
            lastAt = at
            record(at)
        end

        local function validateTime(at)
            if type(at) ~= "number" or at < lastAt then
                return Result.err("guidance_time_regressed")
            end
            return Result.ok(at)
        end

        function service:setAvailability(isAvailable, at)
            local valid = validateTime(at)
            if not valid.ok or type(isAvailable) ~= "boolean" then
                return valid.ok and Result.err("invalid_guidance_availability") or valid
            end
            available = isAvailable
            if mode == "review_only" then
                setState("disabled", at, "review_only")
            elseif not available then
                candidateSpellID = nil
                candidateSince = nil
                visibleSince = nil
                setState("disabled", at, "api_unavailable")
            elseif state == "disabled" then
                setState("waiting", at, "awaiting_recommendation")
            end
            return Result.ok(self:snapshot())
        end

        function service:observe(recommendation, at)
            local valid = validateTime(at)
            if not valid.ok then
                return valid
            end
            if not SafeValue.is(recommendation) then
                return Result.err("invalid_recommendation")
            end
            if mode == "review_only" then
                setState("disabled", at, "review_only")
                return Result.ok(self:snapshot())
            end
            if not available then
                setState("disabled", at, "api_unavailable")
                return Result.ok(self:snapshot())
            end
            if recommendation.kind ~= "plain" then
                candidateSpellID = nil
                candidateSince = nil
                visibleSince = nil
                setState("waiting", at, recommendation.reason)
                return Result.ok(self:snapshot())
            end
            if type(recommendation.value) ~= "number" then
                return Result.err("invalid_recommendation_spell")
            end

            if candidateSpellID ~= recommendation.value then
                candidateSpellID = recommendation.value
                candidateSince = at
                visibleSince = nil
                if mode == "full" then
                    visibleSince = at
                    setState("visible", at, "full_guidance")
                else
                    setState("delay_timer", at, "delay_started")
                end
                return Result.ok(self:snapshot())
            end

            if mode == "full" and state ~= "visible" then
                visibleSince = at
                setState("visible", at, "full_guidance")
            end
            return self:tick(at)
        end

        function service:tick(at)
            local valid = validateTime(at)
            if not valid.ok then
                return valid
            end
            lastAt = at
            if mode == "delayed" and state == "delay_timer" and candidateSince ~= nil then
                local ready = policy:isReady(candidateSince, at)
                if ready.ok and ready.value then
                    visibleSince = at
                    setState("visible", at, "delay_elapsed")
                end
            end
            return Result.ok(self:snapshot())
        end

        function service:requestRescue(at, source)
            local valid = validateTime(at)
            if not valid.ok then
                return valid
            end
            if source ~= "user" then
                return Result.err("rescue_requires_user_action")
            end
            if mode == "review_only" or not available or candidateSpellID == nil then
                return Result.err("rescue_unavailable")
            end
            visibleSince = at
            setState("visible", at, "manual_rescue")
            return Result.ok(self:snapshot())
        end

        function service:snapshot()
            return {
                state = state,
                mode = mode,
                recommendationSpellID = state == "visible" and candidateSpellID or nil,
                candidateSpellID = candidateSpellID,
                candidateSince = candidateSince,
                visibleSince = visibleSince,
                reason = reason,
            }
        end

        function service:history()
            return history:snapshot()
        end

        function service:reset()
            state = (mode == "review_only" or not available) and "disabled" or "waiting"
            candidateSpellID = nil
            candidateSince = nil
            visibleSince = nil
            reason = mode == "review_only" and "review_only"
                or (not available and "api_unavailable" or "awaiting_recommendation")
            lastAt = 0
            history:reset()
        end

        record(0)
        return Result.ok(service)
    end

    return GuidanceService
end)

assert(registration.ok, registration.code)
