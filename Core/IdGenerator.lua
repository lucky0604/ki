local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Core/IdGenerator.lua")

local registration = Ki.registerModule("Core.IdGenerator", { "Core.Result" }, function(dependencies)
    local Result = dependencies["Core.Result"]
    local IdGenerator = {}

    function IdGenerator.new(prefix, startAt)
        if type(prefix) ~= "string" or prefix == "" then
            return Result.err("invalid_id_prefix")
        end
        local initial = startAt or 0
        if type(initial) ~= "number" or initial < 0 or initial % 1 ~= 0 then
            return Result.err("invalid_id_start")
        end

        local current = initial
        local generator = {}

        function generator:next()
            current = current + 1
            return prefix .. "-" .. tostring(current)
        end

        function generator:reset()
            current = initial
        end

        function generator:snapshot()
            return { prefix = prefix, current = current }
        end

        return Result.ok(generator)
    end

    return IdGenerator
end)

assert(registration.ok, registration.code)
