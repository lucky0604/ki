local Manifest = dofile("scripts/manifest_lib.lua")

local options = {
    channel = "retail",
    interface = "120007",
    version = "0.1.0-dev",
    author = "ki contributors",
    dist = "dist",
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
    elseif key == "--dist" then
        options.dist = value
    else
        io.stderr:write("unknown argument: " .. tostring(key) .. "\n")
        os.exit(2)
    end
    index = index + 2
end

local function shellQuote(value)
    return "'" .. string.gsub(value, "'", "'\\''") .. "'"
end

local function commandSucceeded(command)
    local first, _, third = os.execute(command)
    return first == true or first == 0 or third == 0
end

local function safeBuildPath(path)
    return (path == "dist" or string.sub(path, 1, 5) == "dist/")
        and string.match(path, "^[%w%._/-]+$") ~= nil
        and string.find(path, "..", 1, true) == nil
end

local function ensureDirectory(path)
    return commandSucceeded("mkdir -p " .. shellQuote(path))
end

local function copyFile(source, target)
    local contents, readError = Manifest.readFile(source)
    if contents == nil then
        return nil, readError
    end
    local directory = string.match(target, "^(.*)/[^/]+$")
    if directory ~= nil and not ensureDirectory(directory) then
        return nil, "mkdir_failed"
    end
    return Manifest.writeFile(target, contents)
end

if not safeBuildPath(options.dist) then
    io.stderr:write("unsafe dist path\n")
    os.exit(2)
end
if not string.match(options.version, "^[%w%._-]+$") then
    io.stderr:write("unsafe version\n")
    os.exit(2)
end
if not string.match(options.interface, "^%d+$") then
    io.stderr:write("invalid interface\n")
    os.exit(2)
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

local stage = options.dist .. "/.stage-" .. options.channel
if not safeBuildPath(stage) then
    io.stderr:write("unsafe stage path\n")
    os.exit(2)
end
if not commandSucceeded("rm -rf " .. shellQuote(stage)) then
    io.stderr:write("unable to clean stage\n")
    os.exit(1)
end
if not ensureDirectory(stage .. "/Ki") then
    io.stderr:write("unable to create stage\n")
    os.exit(1)
end

for _, path in ipairs(rendered.files) do
    local ok, reason = copyFile(path, stage .. "/Ki/" .. path)
    if not ok then
        io.stderr:write("copy failed: " .. path .. ": " .. tostring(reason) .. "\n")
        os.exit(1)
    end
end

local packageDocuments = {
    "LICENSE",
    "CHANGELOG.md",
    "COMPLIANCE.md",
    "THIRD_PARTY_NOTICES.md",
}
for _, path in ipairs(packageDocuments) do
    local ok, reason = copyFile(path, stage .. "/Ki/" .. path)
    if not ok then
        io.stderr:write("copy failed: " .. path .. ": " .. tostring(reason) .. "\n")
        os.exit(1)
    end
end

local tocOk, tocError = Manifest.writeFile(stage .. "/Ki/Ki.toc", rendered.value)
if not tocOk then
    io.stderr:write("toc write failed: " .. tostring(tocError) .. "\n")
    os.exit(1)
end

if not ensureDirectory(options.dist) then
    io.stderr:write("unable to create dist\n")
    os.exit(1)
end

local archiveName =
    string.format("ki-%s-%s-%s.zip", options.version, options.channel, options.interface)
local archivePath = options.dist .. "/" .. archiveName
if not commandSucceeded("rm -f " .. shellQuote(archivePath)) then
    io.stderr:write("unable to remove old archive\n")
    os.exit(1)
end

commandSucceeded("find " .. shellQuote(stage .. "/Ki") .. " -exec touch -t 198001010000 {} +")

local pwdPipe = io.popen("pwd", "r")
local root = pwdPipe and pwdPipe:read("*l") or nil
if pwdPipe then
    pwdPipe:close()
end
if root == nil then
    io.stderr:write("unable to resolve project root\n")
    os.exit(1)
end
local absoluteArchive = root .. "/" .. archivePath
local zipCommand = "cd "
    .. shellQuote(stage)
    .. " && find Ki -type f | LC_ALL=C sort | zip -X -q "
    .. shellQuote(absoluteArchive)
    .. " -@"
if not commandSucceeded(zipCommand) then
    io.stderr:write("zip failed\n")
    os.exit(1)
end

local manifestPath = archivePath .. ".manifest.json"
local json = {
    "{",
    '  "schemaVersion": 1,',
    '  "channel": "' .. options.channel .. '",',
    '  "interface": "' .. options.interface .. '",',
    '  "version": "' .. options.version .. '",',
    '  "files": [',
}
local packagedFiles = { "Ki/Ki.toc" }
for _, path in ipairs(rendered.files) do
    packagedFiles[#packagedFiles + 1] = "Ki/" .. path
end
for _, path in ipairs(packageDocuments) do
    packagedFiles[#packagedFiles + 1] = "Ki/" .. path
end
table.sort(packagedFiles)
for fileIndex, path in ipairs(packagedFiles) do
    local suffix = fileIndex < #packagedFiles and "," or ""
    json[#json + 1] = '    "' .. path .. '"' .. suffix
end
json[#json + 1] = "  ]"
json[#json + 1] = "}"
Manifest.writeFile(manifestPath, table.concat(json, "\n") .. "\n")

local sumsPath = archivePath .. ".sha256"
local sumsCommand = "shasum -a 256 " .. shellQuote(archivePath) .. " > " .. shellQuote(sumsPath)
if not commandSucceeded(sumsCommand) then
    io.stderr:write("sha256 generation failed\n")
    os.exit(1)
end

io.write(archivePath .. "\n")
