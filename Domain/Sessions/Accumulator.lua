local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Domain/Sessions/Accumulator.lua")

local registration = Ki.registerModule(
    "Domain.Sessions.Accumulator",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local Accumulator = {}

        local function copyMetric(metric)
            local reasons = {}
            for reason, count in pairs(metric.reasons) do
                reasons[reason] = count
            end
            return {
                seconds = metric.seconds,
                active = metric.activeSince ~= nil,
                sampleCount = metric.sampleCount,
                droppedSampleCount = metric.droppedSampleCount,
                availableSeconds = metric.availableSeconds,
                unavailableSeconds = metric.unavailableSeconds,
                reasons = reasons,
            }
        end

        function Accumulator.new()
            local metrics = {}
            local finalized = nil
            local lastAt = 0
            local accumulator = {}

            local function ensureMetric(name)
                metrics[name] = metrics[name]
                    or {
                        seconds = 0,
                        activeSince = nil,
                        sampleCount = 0,
                        droppedSampleCount = 0,
                        availableSeconds = 0,
                        unavailableSeconds = 0,
                        reasons = {},
                        lastObservedAt = nil,
                        lastQuality = nil,
                    }
                return metrics[name]
            end

            local function validate(name, at)
                if finalized ~= nil then
                    return Result.err("accumulator_finalized")
                end
                if type(name) ~= "string" or name == "" then
                    return Result.err("invalid_metric_name")
                end
                if type(at) ~= "number" or at < lastAt then
                    return Result.err("accumulator_time_regressed")
                end
                lastAt = at
                return Result.ok(true)
            end

            function accumulator:startInterval(name, at)
                local valid = validate(name, at)
                if not valid.ok then
                    return valid
                end
                local metric = ensureMetric(name)
                if metric.activeSince ~= nil then
                    return Result.err("metric_interval_already_active", { metric = name })
                end
                metric.activeSince = at
                return Result.ok(true)
            end

            function accumulator:stopInterval(name, at)
                local valid = validate(name, at)
                if not valid.ok then
                    return valid
                end
                local metric = ensureMetric(name)
                if metric.activeSince == nil then
                    return Result.err("metric_interval_not_active", { metric = name })
                end
                metric.seconds = metric.seconds + (at - metric.activeSince)
                metric.activeSince = nil
                return Result.ok(metric.seconds)
            end

            function accumulator:observe(name, value, at, quality, reason)
                local valid = validate(name, at)
                if not valid.ok then
                    return valid
                end
                if quality ~= "complete" and quality ~= "partial" and quality ~= "unavailable" then
                    return Result.err("invalid_metric_quality")
                end
                local metric = ensureMetric(name)
                if metric.lastObservedAt ~= nil then
                    local elapsed = at - metric.lastObservedAt
                    if metric.lastQuality == "complete" then
                        metric.availableSeconds = metric.availableSeconds + elapsed
                    else
                        metric.unavailableSeconds = metric.unavailableSeconds + elapsed
                    end
                end
                metric.lastObservedAt = at
                metric.lastQuality = quality
                if quality == "complete" and value ~= nil then
                    metric.sampleCount = metric.sampleCount + 1
                else
                    metric.droppedSampleCount = metric.droppedSampleCount + 1
                    local stableReason = type(reason) == "string" and reason or quality
                    metric.reasons[stableReason] = (metric.reasons[stableReason] or 0) + 1
                end
                return Result.ok(true)
            end

            function accumulator:finalize(at)
                if finalized ~= nil then
                    return Result.ok(finalized)
                end
                if type(at) ~= "number" or at < lastAt then
                    return Result.err("accumulator_time_regressed")
                end
                local snapshot = {}
                for name, metric in pairs(metrics) do
                    if metric.activeSince ~= nil then
                        metric.seconds = metric.seconds + (at - metric.activeSince)
                        metric.activeSince = nil
                    end
                    if metric.lastObservedAt ~= nil then
                        local elapsed = at - metric.lastObservedAt
                        if metric.lastQuality == "complete" then
                            metric.availableSeconds = metric.availableSeconds + elapsed
                        else
                            metric.unavailableSeconds = metric.unavailableSeconds + elapsed
                        end
                        metric.lastObservedAt = at
                    end
                    snapshot[name] = copyMetric(metric)
                end
                finalized = snapshot
                lastAt = at
                return Result.ok(finalized)
            end

            function accumulator:snapshot()
                if finalized ~= nil then
                    return finalized
                end
                local snapshot = {}
                for name, metric in pairs(metrics) do
                    snapshot[name] = copyMetric(metric)
                end
                return snapshot
            end

            return accumulator
        end

        return Accumulator
    end
)

assert(registration.ok, registration.code)
