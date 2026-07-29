local Manifest = dofile("scripts/manifest_lib.lua")

local options = {
    channel = "retail",
    interface = "120007",
    version = "0.1.0-dev",
    author = "ki contributors",
    output = nil,
}

local index = 1
while index <= #arg do
    local key = arg[index]
    local value = arg[index + 1]
    if key == "--channel" then
        options.channel = value
    elseif key == "--interface" then
        options.interface = value
    elseif key == "--version" then
        options.version = value
    elseif key == "--author" then
        options.author = value
    elseif key == "--output" then
        options.output = value
    else
        io.stderr:write("unknown argument: " .. tostring(key) .. "\n")
        os.exit(2)
    end
    index = index + 2
end

local loadResult = Manifest.load()
if not loadResult.ok then
    io.stderr:write(loadResult.code .. "\n")
    os.exit(1)
end

local validation = Manifest.validate(loadResult.value, { channel = options.channel })
if not validation.ok then
    io.stderr:write(validation.code .. "\n")
    os.exit(1)
end

local rendered = Manifest.renderToc(loadResult.value, options)
if not rendered.ok then
    io.stderr:write(rendered.code .. "\n")
    os.exit(1)
end

if options.output ~= nil then
    local ok, reason = Manifest.writeFile(options.output, rendered.value)
    if not ok then
        io.stderr:write("toc_write_failed: " .. tostring(reason) .. "\n")
        os.exit(1)
    end
else
    io.write(rendered.value)
end
