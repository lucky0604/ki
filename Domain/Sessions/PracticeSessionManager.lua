local Ki = assert(
    rawget(_G, "Ki"),
    "Bootstrap.lua must load before Domain/Sessions/PracticeSessionManager.lua"
)

local registration = Ki.registerModule(
    "Domain.Sessions.PracticeSessionManager",
    { "Core.Result", "Core.IdGenerator", "Domain.Sessions.CombatSegment" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local IdGenerator = dependencies["Core.IdGenerator"]
        local CombatSegment = dependencies["Domain.Sessions.CombatSegment"]
        local PracticeSessionManager = {}

        function PracticeSessionManager.new(options)
            options = options or {}
            local practiceIDs = IdGenerator.new("practice", options.practiceIDStart)
            local segmentIDs = IdGenerator.new("segment", options.segmentIDStart)
            if not practiceIDs.ok or not segmentIDs.ok then
                return Result.err("session_id_generator_failed")
            end

            local state = "idle"
            local current = nil
            local finalized = nil
            local tracker = nil
            local lastAt = 0
            local manager = {}

            local function validTime(at)
                if type(at) ~= "number" or at < lastAt then
                    return Result.err("practice_time_regressed")
                end
                lastAt = at
                return Result.ok(true)
            end

            function manager:start(at, source, metadata)
                local valid = validTime(at)
                if not valid.ok then
                    return valid
                end
                if
                    state ~= "idle"
                    and state ~= "reviewed"
                    and state ~= "dropped"
                    and state ~= "aborted"
                then
                    return Result.err("practice_already_active")
                end
                if type(source) ~= "string" then
                    return Result.err("invalid_practice_source")
                end
                local segmentResult = CombatSegment.new({
                    graceSeconds = options.graceSeconds,
                    minimumSeconds = options.minimumSegmentSeconds,
                    idGenerator = segmentIDs.value,
                })
                if not segmentResult.ok then
                    return segmentResult
                end
                tracker = segmentResult.value
                current = {
                    id = practiceIDs.value:next(),
                    source = source,
                    startedAt = at,
                    metadata = metadata or {},
                }
                finalized = nil
                state = "practice_active"
                return Result.ok(self:snapshot())
            end

            function manager:onCombatStarted(at)
                if state ~= "practice_active" then
                    return Result.err("practice_not_active")
                end
                local valid = validTime(at)
                if not valid.ok then
                    return valid
                end
                local activeTracker = assert(tracker)
                return activeTracker:onCombatStarted(at)
            end

            function manager:onCombatEnded(at)
                if state ~= "practice_active" then
                    return Result.err("practice_not_active")
                end
                local valid = validTime(at)
                if not valid.ok then
                    return valid
                end
                local activeTracker = assert(tracker)
                return activeTracker:onCombatEnded(at)
            end

            function manager:tick(at)
                if state ~= "practice_active" then
                    return Result.ok(state)
                end
                local valid = validTime(at)
                if not valid.ok then
                    return valid
                end
                local activeTracker = assert(tracker)
                return activeTracker:tick(at)
            end

            function manager:stop(at, reason)
                if finalized ~= nil then
                    return Result.ok(finalized)
                end
                if state ~= "practice_active" then
                    return Result.err("practice_not_active")
                end
                local valid = validTime(at)
                if not valid.ok then
                    return valid
                end
                state = "practice_finalizing"
                local activeTracker = assert(tracker)
                local active = assert(current)
                local segments = activeTracker:finalize(at)
                if not segments.ok then
                    state = "practice_active"
                    return segments
                end
                local accepted = {}
                local dropped = {}
                for _, segment in ipairs(segments.value) do
                    if segment.status == "finalized" then
                        accepted[#accepted + 1] = segment
                    else
                        dropped[#dropped + 1] = segment
                    end
                end
                finalized = {
                    id = active.id,
                    source = active.source,
                    startedAt = active.startedAt,
                    endedAt = at,
                    duration = at - active.startedAt,
                    reason = reason or "manual",
                    segments = accepted,
                    droppedSegments = dropped,
                    metadata = active.metadata,
                }
                state = #accepted > 0 and "reviewed" or "dropped"
                return Result.ok(finalized)
            end

            function manager:abort(at, reason)
                if state ~= "practice_active" then
                    return Result.err("practice_not_active")
                end
                local valid = validTime(at)
                if not valid.ok then
                    return valid
                end
                local active = assert(current)
                finalized = {
                    id = active.id,
                    startedAt = active.startedAt,
                    endedAt = at,
                    duration = at - active.startedAt,
                    reason = reason or "aborted",
                    aborted = true,
                    segments = {},
                    droppedSegments = {},
                }
                state = "aborted"
                return Result.ok(finalized)
            end

            function manager:stageForPersistence()
                if state ~= "reviewed" then
                    return Result.err("practice_not_reviewed")
                end
                state = "staged_for_persistence"
                return Result.ok(finalized)
            end

            function manager:snapshot()
                return {
                    state = state,
                    current = current,
                    finalized = finalized,
                    combat = tracker and tracker:snapshot() or nil,
                }
            end

            return Result.ok(manager)
        end

        return PracticeSessionManager
    end
)

assert(registration.ok, registration.code)
