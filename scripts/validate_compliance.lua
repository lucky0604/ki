local DEFAULT_PATHS = {
    "Bootstrap.lua",
    "Core",
    "Domain",
    "Adapters",
    "Classes",
    "Presentation",
    "UI",
    "Locales",
    "Simulator",
}

local RULES = {
    {
        code = "forbidden_aura_api",
        pattern = "C_UnitAuras",
        allowedPrefix = "Adapters/WoW/",
    },
    {
        code = "forbidden_aura_api",
        pattern = "UnitAura",
        allowedPrefix = "Adapters/WoW/",
    },
    {
        code = "forbidden_aura_api",
        pattern = "UnitBuff",
        allowedPrefix = "Adapters/WoW/",
    },
    {
        code = "forbidden_aura_api",
        pattern = "UnitDebuff",
        allowedPrefix = "Adapters/WoW/",
    },
    {
        code = "forbidden_combat_log",
        pattern = "CombatLogGetCurrentEventInfo",
        allowedPrefix = nil,
    },
    {
        code = "forbidden_combat_log",
        pattern = "COMBAT_LOG_EVENT_UNFILTERED",
        allowedPrefix = nil,
    },
    {
        code = "wow_api_outside_adapter",
        pattern = "C_AssistedCombat",
        allowedPrefix = "Adapters/WoW/",
    },
    {
        code = "forbidden_automation",
        pattern = "SecureActionButtonTemplate",
        allowedPrefix = nil,
    },
    {
        code = "forbidden_automation",
        pattern = "SetBinding",
        allowedPrefix = nil,
    },
    {
        code = "forbidden_dynamic_code",
        pattern = "loadstring",
        allowedPrefix = nil,
    },
    {
        code = "forbidden_network",
        pattern = "socket.http",
        allowedPrefix = nil,
    },
}

local function startsWith(value, prefix)
    return prefix ~= nil and string.sub(value, 1, #prefix) == prefix
end

local function collectFiles(paths)
    local quoted = {}
    for _, path in ipairs(paths) do
        if
            not string.match(path, "^[%w%._/-]+$")
            or string.find(path, "..", 1, true) ~= nil
            or string.sub(path, 1, 1) == "/"
        then
            return nil, "unsafe_scan_path"
        end
        quoted[#quoted + 1] = "'" .. path .. "'"
    end

    local command = "find "
        .. table.concat(quoted, " ")
        .. " -type f -name '*.lua' 2>/dev/null | LC_ALL=C sort"
    local pipe = io.popen(command, "r")
    if pipe == nil then
        return nil, "scan_failed"
    end

    local files = {}
    for line in pipe:lines() do
        files[#files + 1] = line
    end
    pipe:close()
    return files
end

local paths = #arg > 0 and arg or DEFAULT_PATHS
local files, collectError = collectFiles(paths)
if files == nil then
    io.stderr:write(collectError .. "\n")
    os.exit(1)
end

local violations = 0
for _, path in ipairs(files) do
    local handle = io.open(path, "rb")
    if handle ~= nil then
        local lineNumber = 0
        for line in handle:lines() do
            lineNumber = lineNumber + 1
            for _, rule in ipairs(RULES) do
                if
                    string.find(line, rule.pattern, 1, true) ~= nil
                    and not startsWith(path, rule.allowedPrefix)
                then
                    violations = violations + 1
                    io.stderr:write(
                        string.format("%s:%d: %s (%s)\n", path, lineNumber, rule.code, rule.pattern)
                    )
                end
            end
        end
        handle:close()
    end
end

if violations > 0 then
    io.stderr:write(string.format("compliance failed: %d violation(s)\n", violations))
    os.exit(1)
end

io.write(string.format("compliance ok: %d Lua file(s)\n", #files))
