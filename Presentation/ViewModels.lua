local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Presentation/ViewModels.lua")

local registration = Ki.registerModule(
    "Presentation.ViewModels",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local ViewModels = { version = 1 }

        local function containsForbidden(value, seen)
            if type(value) ~= "table" then
                return false
            end
            if seen[value] then
                return true
            end
            seen[value] = true
            if value.kind == "secret" or value.kind == "error" then
                return true
            end
            for key, child in pairs(value) do
                if key == "opaqueValue" or containsForbidden(child, seen) then
                    return true
                end
            end
            seen[value] = nil
            return false
        end

        function ViewModels.validate(value)
            if type(value) ~= "table" then
                return Result.err("invalid_view_model")
            end
            if containsForbidden(value, {}) then
                return Result.err("unsafe_view_model_value")
            end
            return Result.ok(value)
        end

        return ViewModels
    end
)

assert(registration.ok, registration.code)
