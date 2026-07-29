local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Domain/Sessions/CombatSegment.lua")

local registration = Ki.registerModule(
    "Domain.Sessions.CombatSegment",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local CombatSegment = {}

        local function copySegment(segment)
            return {
                id = segment.id,
                startedAt = segment.startedAt,
                endedAt = segment.endedAt,
                duration = segment.duration,
                status = segment.status,
                dropReason = segment.dropReason,
            }
        end

        function CombatSegment.new(options)
            options = options or {}
            local grace = options.graceSeconds or 3
            local minimum = options.minimumSeconds or 1
            local idGenerator = options.idGenerator
            if
                type(grace) ~= "number"
                or grace < 0
                or type(minimum) ~= "number"
                or minimum < 0
                or type(idGenerator) ~= "table"
                or type(idGenerator.next) ~= "function"
            then
                return Result.err("invalid_combat_segment_options")
            end

            local state = "between_segments"
            local current = nil
            local graceStartedAt = nil
            local segments = {}
            local lastAt = 0
            local tracker = {}

            local function validTime(at)
                if type(at) ~= "number" or at < lastAt then
                    return Result.err("segment_time_regressed")
                end
                lastAt = at
                return Result.ok(true)
            end

            local function complete(at)
                local active = assert(current)
                active.endedAt = at
                active.duration = at - active.startedAt
                if active.duration < minimum then
                    active.status = "dropped"
                    active.dropReason = "too_short"
                else
                    active.status = "finalized"
                end
                segments[#segments + 1] = active
                current = nil
                graceStartedAt = nil
                state = "between_segments"
            end

            function tracker:onCombatStarted(at)
                local valid = validTime(at)
                if not valid.ok then
                    return valid
                end
                if state == "in_combat" then
                    return Result.ok(false)
                end
                if state == "segment_grace" then
                    state = "in_combat"
                    graceStartedAt = nil
                    return Result.ok(true)
                end
                current = {
                    id = idGenerator:next(),
                    startedAt = at,
                    status = "active",
                }
                state = "in_combat"
                return Result.ok(true)
            end

            function tracker:onCombatEnded(at)
                local valid = validTime(at)
                if not valid.ok then
                    return valid
                end
                if state ~= "in_combat" then
                    return Result.err("combat_end_without_start")
                end
                state = "segment_grace"
                graceStartedAt = at
                return Result.ok(true)
            end

            function tracker:tick(at)
                local valid = validTime(at)
                if not valid.ok then
                    return valid
                end
                if state == "segment_grace" and at - graceStartedAt >= grace then
                    complete(graceStartedAt)
                end
                return Result.ok(state)
            end

            function tracker:finalize(at)
                local valid = validTime(at)
                if not valid.ok then
                    return valid
                end
                if current ~= nil then
                    local endAt = state == "segment_grace" and graceStartedAt or at
                    complete(endAt)
                end
                local result = {}
                for index, segment in ipairs(segments) do
                    result[index] = copySegment(segment)
                end
                return Result.ok(result)
            end

            function tracker:snapshot()
                local result = {}
                for index, segment in ipairs(segments) do
                    result[index] = copySegment(segment)
                end
                return {
                    state = state,
                    current = current and copySegment(current) or nil,
                    segments = result,
                }
            end

            return Result.ok(tracker)
        end

        return CombatSegment
    end
)

assert(registration.ok, registration.code)
