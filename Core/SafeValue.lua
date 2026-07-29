local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Core/SafeValue.lua")

local registration = Ki.registerModule("Core.SafeValue", { "Core.Result" }, function(dependencies)
    local Result = dependencies["Core.Result"]
    local SafeValue = {}

    local function reasonOrDefault(reason, fallback)
        if type(reason) == "string" and reason ~= "" then
            return reason
        end
        return fallback
    end

    function SafeValue.plain(value)
        if value == nil then
            return SafeValue.missing("nil_value")
        end
        return { kind = "plain", value = value }
    end

    function SafeValue.secret(reason)
        return { kind = "secret", reason = reasonOrDefault(reason, "secret_value") }
    end

    function SafeValue.missing(reason)
        return { kind = "missing", reason = reasonOrDefault(reason, "missing_value") }
    end

    function SafeValue.error(reason)
        return { kind = "error", reason = reasonOrDefault(reason, "access_error") }
    end

    function SafeValue.is(value)
        if type(value) ~= "table" then
            return false
        end
        if value.kind == "plain" then
            return value.value ~= nil and value.reason == nil
        end
        return (value.kind == "secret" or value.kind == "missing" or value.kind == "error")
            and value.value == nil
            and type(value.reason) == "string"
    end

    function SafeValue.get(value)
        if not SafeValue.is(value) then
            return Result.err("invalid_safe_value")
        end
        if value.kind ~= "plain" then
            return Result.err("safe_value_not_plain", { kind = value.kind, reason = value.reason })
        end
        return Result.ok(value.value)
    end

    function SafeValue.snapshot(value)
        if not SafeValue.is(value) then
            return { kind = "error", reason = "invalid_safe_value" }
        end
        if value.kind == "plain" then
            return { kind = "plain", value = value.value }
        end
        return { kind = value.kind, reason = value.reason }
    end

    return SafeValue
end)

assert(registration.ok, registration.code)
