local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Domain/Sessions/Finalizer.lua")

local registration = Ki.registerModule(
    "Domain.Sessions.Finalizer",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local Finalizer = {}

        function Finalizer.new(build)
            if type(build) ~= "function" then
                return Result.err("invalid_finalizer")
            end
            local cached = nil
            local finalizer = {}

            function finalizer:finalize(...)
                if cached ~= nil then
                    return Result.ok(cached)
                end
                local ok, value = pcall(build, ...)
                if not ok then
                    return Result.err("finalization_failed")
                end
                cached = value
                return Result.ok(cached)
            end

            function finalizer:isFinalized()
                return cached ~= nil
            end

            return Result.ok(finalizer)
        end

        return Finalizer
    end
)

assert(registration.ok, registration.code)
