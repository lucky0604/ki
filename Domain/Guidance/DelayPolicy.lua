local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Domain/Guidance/DelayPolicy.lua")

local registration = Ki.registerModule(
    "Domain.Guidance.DelayPolicy",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local DelayPolicy = {}

        function DelayPolicy.new(delaySeconds)
            if type(delaySeconds) ~= "number" or delaySeconds < 0 then
                return Result.err("invalid_guidance_delay")
            end
            local policy = {}

            function policy:delay()
                return delaySeconds
            end

            function policy:isReady(candidateSince, now)
                if
                    type(candidateSince) ~= "number"
                    or type(now) ~= "number"
                    or now < candidateSince
                then
                    return Result.err("invalid_guidance_time")
                end
                return Result.ok(now - candidateSince >= delaySeconds)
            end

            return Result.ok(policy)
        end

        return DelayPolicy
    end
)

assert(registration.ok, registration.code)
