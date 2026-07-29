local existing = rawget(_G, "Ki")

if type(existing) == "table" and existing.__bootstrapVersion == 1 then
    return existing
end

local Ki = type(existing) == "table" and existing or {}
rawset(_G, "Ki", Ki)

local registry = {}
local registrationOrder = {}
local instances = {}
local diagnostics = {}
local state = "idle"

local function result(ok, value, code, details)
    if ok then
        return { ok = true, value = value }
    end

    return {
        ok = false,
        code = code,
        details = details,
    }
end

local function addDiagnostic(code, details)
    diagnostics[#diagnostics + 1] = {
        code = code,
        details = details,
    }
end

local function shallowCopy(source)
    local copy = {}
    for key, value in pairs(source) do
        copy[key] = value
    end
    return copy
end

function Ki.registerModule(name, dependencies, factory)
    if type(name) ~= "string" or name == "" then
        return result(false, nil, "invalid_module_name")
    end

    if registry[name] ~= nil then
        return result(false, nil, "duplicate_module", { name = name })
    end

    if type(dependencies) ~= "table" then
        return result(false, nil, "invalid_module_dependencies", { name = name })
    end

    if type(factory) ~= "function" then
        return result(false, nil, "invalid_module_factory", { name = name })
    end

    registry[name] = {
        dependencies = dependencies,
        factory = factory,
    }
    registrationOrder[#registrationOrder + 1] = name

    return result(true, name)
end

function Ki.boot(context)
    if state == "booted" then
        return result(true, instances)
    end

    if state == "booting" then
        return result(false, nil, "bootstrap_reentry")
    end

    state = "booting"
    local candidate = {}

    for _, name in ipairs(registrationOrder) do
        local definition = registry[name]
        local resolved = {}

        for _, dependencyName in ipairs(definition.dependencies) do
            local dependency = candidate[dependencyName]
            if dependency == nil then
                state = "idle"
                addDiagnostic("missing_module_dependency", {
                    module = name,
                    dependency = dependencyName,
                })
                return result(false, nil, "missing_module_dependency", {
                    module = name,
                    dependency = dependencyName,
                })
            end
            resolved[dependencyName] = dependency
        end

        local ok, moduleOrError = pcall(definition.factory, resolved, context or {})
        if not ok then
            state = "idle"
            addDiagnostic("module_initialization_failed", {
                module = name,
                reason = tostring(moduleOrError),
            })
            return result(false, nil, "module_initialization_failed", {
                module = name,
            })
        end

        if moduleOrError == nil then
            state = "idle"
            addDiagnostic("module_returned_nil", { module = name })
            return result(false, nil, "module_returned_nil", { module = name })
        end

        candidate[name] = moduleOrError
    end

    instances = candidate
    state = "booted"
    return result(true, instances)
end

function Ki.reset()
    if state == "booted" then
        for index = #registrationOrder, 1, -1 do
            local instance = instances[registrationOrder[index]]
            if type(instance) == "table" and type(instance.reset) == "function" then
                pcall(instance.reset, instance)
            end
        end
    end

    instances = {}
    state = "idle"
    return result(true, true)
end

function Ki.getModule(name)
    return instances[name]
end

function Ki.getDiagnostics()
    local copy = {}
    for index, entry in ipairs(diagnostics) do
        copy[index] = shallowCopy(entry)
    end
    return copy
end

function Ki.getBootstrapState()
    return state
end

Ki.__bootstrapVersion = 1

return Ki
