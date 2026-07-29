local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Simulator/SnapshotSerializer.lua")

local registration = Ki.registerModule(
    "Simulator.SnapshotSerializer",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local SnapshotSerializer = {}

        local function sortedKeys(value)
            local keys = {}
            for key in pairs(value) do
                keys[#keys + 1] = key
            end
            table.sort(keys, function(left, right)
                return tostring(left) < tostring(right)
            end)
            return keys
        end

        local function serialize(value, seen)
            local valueType = type(value)
            if valueType == "nil" then
                return "null"
            elseif valueType == "boolean" or valueType == "number" then
                return valueType == "number" and string.format("%.6f", value) or tostring(value)
            elseif valueType == "string" then
                return string.format("%q", value)
            elseif valueType ~= "table" then
                return nil, "unsupported_snapshot_value"
            end
            ---@cast value table
            if seen[value] then
                return nil, "snapshot_cycle"
            end
            seen[value] = true
            local parts = {}
            for _, key in ipairs(sortedKeys(value)) do
                local encodedKey, keyError = serialize(key, seen)
                if encodedKey == nil then
                    return nil, keyError
                end
                local encodedValue, valueError = serialize(value[key], seen)
                if encodedValue == nil then
                    return nil, valueError
                end
                parts[#parts + 1] = encodedKey .. ":" .. encodedValue
            end
            seen[value] = nil
            return "{" .. table.concat(parts, ",") .. "}"
        end

        function SnapshotSerializer.serialize(value)
            local encoded, reason = serialize(value, {})
            if encoded == nil then
                return Result.err(reason)
            end
            return Result.ok(encoded)
        end

        function SnapshotSerializer.firstDifference(expected, actual, path)
            path = path or "$"
            if type(expected) ~= type(actual) then
                return path
            end
            if type(expected) ~= "table" then
                if expected == actual then
                    return nil
                end
                return path
            end
            for _, key in ipairs(sortedKeys(expected)) do
                if actual[key] == nil and expected[key] ~= nil then
                    return path .. "." .. tostring(key)
                end
                local child = SnapshotSerializer.firstDifference(
                    expected[key],
                    actual[key],
                    path .. "." .. tostring(key)
                )
                if child ~= nil then
                    return child
                end
            end
            return nil
        end

        return SnapshotSerializer
    end
)

assert(registration.ok, registration.code)
