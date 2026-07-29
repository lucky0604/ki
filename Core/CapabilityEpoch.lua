local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Core/CapabilityEpoch.lua")

local registration = Ki.registerModule(
    "Core.CapabilityEpoch",
    { "Core.Result", "Core.Capabilities" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local Capabilities = dependencies["Core.Capabilities"]
        local CapabilityEpoch = {}

        local function equivalent(left, right)
            if left.contextKey ~= right.contextKey then
                return false
            end
            for _, key in ipairs(Capabilities.keys()) do
                if left[key] ~= right[key] then
                    return false
                end
            end
            return true
        end

        function CapabilityEpoch.new(initial)
            local normalized = Capabilities.normalize(initial)
            if not normalized.ok then
                return normalized
            end
            local current = normalized.value
            current.epoch = current.epoch > 0 and current.epoch or 1
            local history = {}
            local tracker = {}

            function tracker:current()
                return current
            end

            function tracker:update(candidate)
                local nextSet = Capabilities.normalize(candidate)
                if not nextSet.ok then
                    return nextSet
                end
                if nextSet.value.observedAt < current.observedAt then
                    return Result.err("capability_time_regressed")
                end
                if equivalent(current, nextSet.value) then
                    current.observedAt = nextSet.value.observedAt
                    return Result.ok({ changed = false, current = current })
                end

                history[#history + 1] = {
                    epoch = current.epoch,
                    contextKey = current.contextKey,
                    startedAt = current.observedAt,
                    endedAt = nextSet.value.observedAt,
                }
                nextSet.value.epoch = current.epoch + 1
                current = nextSet.value
                return Result.ok({ changed = true, current = current })
            end

            function tracker:snapshot()
                local epochs = {}
                for index, entry in ipairs(history) do
                    epochs[index] = {
                        epoch = entry.epoch,
                        contextKey = entry.contextKey,
                        startedAt = entry.startedAt,
                        endedAt = entry.endedAt,
                    }
                end
                return { current = current, history = epochs }
            end

            return Result.ok(tracker)
        end

        return CapabilityEpoch
    end
)

assert(registration.ok, registration.code)
