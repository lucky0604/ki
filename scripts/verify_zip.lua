local archive = arg[1]
if archive == nil or not string.match(archive, "^dist/[%w%._/-]+%.zip$") then
    io.stderr:write("usage: lua scripts/verify_zip.lua dist/<archive>.zip\n")
    os.exit(2)
end

local function shellQuote(value)
    return "'" .. string.gsub(value, "'", "'\\''") .. "'"
end

local pipe = io.popen("unzip -Z1 " .. shellQuote(archive), "r")
if pipe == nil then
    io.stderr:write("unable to inspect archive\n")
    os.exit(1)
end

local required = {
    ["Ki/Ki.toc"] = false,
    ["Ki/Bootstrap.lua"] = false,
    ["Ki/LICENSE"] = false,
    ["Ki/COMPLIANCE.md"] = false,
}
local forbidden = {
    "^Ki/tests/",
    "^Ki/evidence/",
    "^Ki/KiProbe/",
    "^Ki/config/",
    "^Ki/scripts/",
    "%.DS_Store$",
    "%.git/",
}
local count = 0
for path in pipe:lines() do
    count = count + 1
    if string.sub(path, 1, 3) ~= "Ki/" then
        io.stderr:write("archive has invalid root: " .. path .. "\n")
        os.exit(1)
    end
    for _, pattern in ipairs(forbidden) do
        if string.find(path, pattern) ~= nil then
            io.stderr:write("archive contains forbidden path: " .. path .. "\n")
            os.exit(1)
        end
    end
    if required[path] ~= nil then
        required[path] = true
    end
end
pipe:close()

for path, present in pairs(required) do
    if not present then
        io.stderr:write("archive missing required path: " .. path .. "\n")
        os.exit(1)
    end
end

io.write(string.format("zip ok: %s files=%d\n", archive, count))
