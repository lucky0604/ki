local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Core/Result.lua")

local registration = Ki.registerModule("Core.Result", {}, function()
    local Result = {}

    function Result.ok(value)
        return { ok = true, value = value }
    end

    function Result.err(code, details)
        if type(code) ~= "string" or code == "" then
            code = "invalid_error_code"
        end
        return { ok = false, code = code, details = details }
    end

    function Result.is(value)
        return type(value) == "table"
            and type(value.ok) == "boolean"
            and (value.ok or type(value.code) == "string")
    end

    function Result.map(result, mapper)
        if not Result.is(result) then
            return Result.err("invalid_result")
        end
        if not result.ok then
            return result
        end
        if type(mapper) ~= "function" then
            return Result.err("invalid_mapper")
        end

        local ok, mapped = pcall(mapper, result.value)
        if not ok then
            return Result.err("result_map_failed")
        end
        return Result.ok(mapped)
    end

    function Result.unwrapOr(result, fallback)
        if Result.is(result) and result.ok then
            return result.value
        end
        return fallback
    end

    return Result
end)

assert(registration.ok, registration.code)
