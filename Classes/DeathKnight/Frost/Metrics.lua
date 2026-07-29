local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Frost/Metrics.lua")

local registration = Ki.registerModule(
    "Classes.DeathKnight.Frost.Metrics",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local Metrics = {}

        local function allRunesReady(runes)
            if type(runes) ~= "table" or #runes ~= 6 then
                return nil
            end
            for _, rune in ipairs(runes) do
                if type(rune) ~= "table" or type(rune.ready) ~= "boolean" then
                    return nil
                end
                if not rune.ready then
                    return false
                end
            end
            return true
        end

        function Metrics.new()
            local cappedSeconds = 0
            local availableSeconds = 0
            local unavailableSeconds = 0
            local sampleCount = 0
            local droppedSampleCount = 0
            local reasons = {}
            local lastAt = nil
            local lastQuality = nil
            local lastCapped = false
            local finalized = nil
            local metric = {}

            local function accrue(at)
                if lastAt == nil then
                    return
                end
                local elapsed = at - lastAt
                if lastQuality == "complete" then
                    availableSeconds = availableSeconds + elapsed
                    if lastCapped then
                        cappedSeconds = cappedSeconds + elapsed
                    end
                else
                    unavailableSeconds = unavailableSeconds + elapsed
                end
            end

            function metric:observe(at, runes, quality, reason)
                if finalized ~= nil then
                    return Result.err("frost_metric_finalized")
                end
                if type(at) ~= "number" or (lastAt ~= nil and at < lastAt) then
                    return Result.err("frost_metric_time_regressed")
                end
                if quality ~= "complete" and quality ~= "partial" and quality ~= "unavailable" then
                    return Result.err("invalid_frost_metric_quality")
                end
                accrue(at)
                if quality == "complete" then
                    local capped = allRunesReady(runes)
                    if capped == nil then
                        return Result.err("invalid_rune_snapshot")
                    end
                    sampleCount = sampleCount + 1
                    lastCapped = capped
                else
                    droppedSampleCount = droppedSampleCount + 1
                    lastCapped = false
                    local stableReason = reason or quality
                    reasons[stableReason] = (reasons[stableReason] or 0) + 1
                end
                lastAt = at
                lastQuality = quality
                return Result.ok(true)
            end

            function metric:finalize(at, practiceDuration)
                if finalized ~= nil then
                    return Result.ok(finalized)
                end
                if
                    type(at) ~= "number"
                    or type(practiceDuration) ~= "number"
                    or practiceDuration < 0
                    or (lastAt ~= nil and at < lastAt)
                then
                    return Result.err("invalid_frost_metric_finalize")
                end
                accrue(at)
                local observed = availableSeconds + unavailableSeconds
                local coverage = observed > 0 and availableSeconds / observed or 0
                local qualityState = coverage >= 0.95 and "complete"
                    or (observed > 0 and "partial" or "unavailable")
                finalized = {
                    key = "rune_cap_seconds",
                    value = cappedSeconds,
                    duration = practiceDuration,
                    algorithmVersion = 1,
                    quality = {
                        state = qualityState,
                        availableSeconds = availableSeconds,
                        unavailableSeconds = unavailableSeconds,
                        coverageRatio = coverage,
                        sampleCount = sampleCount,
                        droppedSampleCount = droppedSampleCount,
                        reasons = reasons,
                    },
                }
                return Result.ok(finalized)
            end

            return Result.ok(metric)
        end

        return Metrics
    end
)

assert(registration.ok, registration.code)
