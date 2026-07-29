local Manifest = dofile("scripts/manifest_lib.lua")

local channel = arg[1] or "retail"
local loadResult = Manifest.load()
if not loadResult.ok then
    io.stderr:write(loadResult.code .. "\n")
    os.exit(1)
end

local validation = Manifest.validate(loadResult.value, { channel = channel })
if not validation.ok then
    io.stderr:write(validation.code)
    if validation.details and validation.details.path then
        io.stderr:write(": " .. validation.details.path)
    end
    io.stderr:write("\n")
    os.exit(1)
end

local ordered = Manifest.order(loadResult.value, channel)
io.write(string.format("manifest ok: channel=%s modules=%d\n", channel, #ordered.value))
