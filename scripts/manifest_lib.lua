local Manifest = {}

local PRODUCTION_ROOTS = {
    "Core/",
    "Domain/",
    "Adapters/",
    "Classes/",
    "Presentation/",
    "UI/",
    "Locales/",
    "Simulator/",
}

local ALLOWED_CHANNELS = {
    retail = true,
    ptr = true,
    i0 = true,
}

local function fileExists(path)
    local handle = io.open(path, "rb")
    if handle == nil then
        return false
    end
    handle:close()
    return true
end

local function readFile(path)
    local handle, reason = io.open(path, "rb")
    if handle == nil then
        return nil, reason
    end
    local contents = handle:read("*a")
    handle:close()
    return contents
end

local function writeFile(path, contents)
    local handle, reason = io.open(path, "wb")
    if handle == nil then
        return nil, reason
    end
    handle:write(contents)
    handle:close()
    return true
end

local function contains(list, expected)
    for _, value in ipairs(list) do
        if value == expected then
            return true
        end
    end
    return false
end

local function isProductionPath(path)
    if path == "Bootstrap.lua" then
        return true
    end
    for _, prefix in ipairs(PRODUCTION_ROOTS) do
        if string.sub(path, 1, #prefix) == prefix then
            return true
        end
    end
    return false
end

local function listProductionLuaFiles()
    local command = table.concat({
        "find Bootstrap.lua Core Domain Adapters Classes Presentation UI Locales Simulator",
        "-type f -name '*.lua' 2>/dev/null | LC_ALL=C sort",
    }, " ")
    local pipe = io.popen(command, "r")
    if pipe == nil then
        return nil, "unable_to_scan_production_files"
    end

    local files = {}
    for line in pipe:lines() do
        files[#files + 1] = line
    end
    pipe:close()
    return files
end

local function fail(code, details)
    return {
        ok = false,
        code = code,
        details = details,
    }
end

function Manifest.load(path)
    local ok, value = pcall(dofile, path or "config/module_manifest.lua")
    if not ok then
        return fail("manifest_load_failed", { reason = tostring(value) })
    end
    return { ok = true, value = value }
end

function Manifest.validate(manifest, options)
    options = options or {}
    if type(manifest) ~= "table" or manifest.schemaVersion ~= 1 then
        return fail("unsupported_manifest_schema")
    end
    if type(manifest.modules) ~= "table" then
        return fail("missing_manifest_modules")
    end

    local byPath = {}
    for index, module in ipairs(manifest.modules) do
        if type(module) ~= "table" then
            return fail("invalid_manifest_module", { index = index })
        end
        if type(module.path) ~= "string" or not string.match(module.path, "^[%w%._/-]+%.lua$") then
            return fail("invalid_module_path", { index = index })
        end
        if
            string.find(module.path, "..", 1, true) ~= nil
            or string.sub(module.path, 1, 1) == "/"
        then
            return fail("unsafe_module_path", { path = module.path })
        end
        if not isProductionPath(module.path) then
            return fail("module_outside_production_roots", { path = module.path })
        end
        if byPath[module.path] ~= nil then
            return fail("duplicate_module_path", { path = module.path })
        end
        if type(module.phase) ~= "string" or type(module.channels) ~= "table" then
            return fail("invalid_module_metadata", { path = module.path })
        end
        if type(module.after) ~= "table" or type(module.devOnly) ~= "boolean" then
            return fail("invalid_module_metadata", { path = module.path })
        end
        for _, channel in ipairs(module.channels) do
            if not ALLOWED_CHANNELS[channel] then
                return fail("unknown_module_channel", { path = module.path, channel = channel })
            end
        end
        if options.checkFiles ~= false and not fileExists(module.path) then
            return fail("missing_module_file", { path = module.path })
        end
        byPath[module.path] = module
    end

    for _, module in ipairs(manifest.modules) do
        for _, dependency in ipairs(module.after) do
            if byPath[dependency] == nil then
                return fail("unknown_module_dependency", {
                    path = module.path,
                    dependency = dependency,
                })
            end
        end
    end

    local orderResult = Manifest.order(manifest, options.channel or "retail")
    if not orderResult.ok then
        return orderResult
    end

    if options.checkClassification ~= false then
        local files, scanError = listProductionLuaFiles()
        if files == nil then
            return fail(scanError)
        end
        for _, path in ipairs(files) do
            if byPath[path] == nil then
                return fail("unclassified_production_module", { path = path })
            end
        end
    end

    return { ok = true, value = true }
end

function Manifest.order(manifest, channel)
    if not ALLOWED_CHANNELS[channel] then
        return fail("unknown_build_channel", { channel = channel })
    end

    local selected = {}
    local byPath = {}
    for _, module in ipairs(manifest.modules or {}) do
        if
            contains(module.channels or {}, channel) and not (module.devOnly and channel ~= "i0")
        then
            selected[#selected + 1] = module
            byPath[module.path] = module
        end
    end

    local indegree = {}
    local outgoing = {}
    for _, module in ipairs(selected) do
        indegree[module.path] = 0
        outgoing[module.path] = {}
    end

    for _, module in ipairs(selected) do
        for _, dependency in ipairs(module.after) do
            if byPath[dependency] == nil then
                return fail("excluded_module_dependency", {
                    path = module.path,
                    dependency = dependency,
                    channel = channel,
                })
            end
            indegree[module.path] = indegree[module.path] + 1
            outgoing[dependency][#outgoing[dependency] + 1] = module.path
        end
    end

    local ordered = {}
    local emitted = {}
    while #ordered < #selected do
        local progressed = false
        for _, module in ipairs(selected) do
            if not emitted[module.path] and indegree[module.path] == 0 then
                emitted[module.path] = true
                ordered[#ordered + 1] = module.path
                for _, dependent in ipairs(outgoing[module.path]) do
                    indegree[dependent] = indegree[dependent] - 1
                end
                progressed = true
            end
        end
        if not progressed then
            return fail("module_dependency_cycle", { channel = channel })
        end
    end

    return { ok = true, value = ordered }
end

function Manifest.renderToc(manifest, options)
    options = options or {}
    local orderResult = Manifest.order(manifest, options.channel or "retail")
    if not orderResult.ok then
        return orderResult
    end

    local template, readError = readFile(options.template or "Ki.toc.template")
    if template == nil then
        return fail("toc_template_read_failed", { reason = readError })
    end

    local replacements = {
        INTERFACE = options.interface or "0",
        AUTHOR = options.author or "ki contributors",
        VERSION = options.version or "0.0.0-dev",
        FILES = table.concat(orderResult.value, "\n"),
    }

    local rendered = string.gsub(template, "@([A-Z_]+)@", function(key)
        return replacements[key] or ("@" .. key .. "@")
    end)

    if string.find(rendered, "@[A-Z_]+@") ~= nil then
        return fail("unresolved_toc_token")
    end

    return { ok = true, value = rendered, files = orderResult.value }
end

function Manifest.writeFile(path, contents)
    return writeFile(path, contents)
end

function Manifest.readFile(path)
    return readFile(path)
end

return Manifest
