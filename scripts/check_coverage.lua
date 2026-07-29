local threshold = tonumber(arg[1]) or 85
local path = arg[2] or "luacov.report.out"
local handle, reason = io.open(path, "r")
if handle == nil then
    io.stderr:write("unable to read coverage report: " .. tostring(reason) .. "\n")
    os.exit(2)
end

local contents = handle:read("*a")
handle:close()
local coverage = contents:match("\nTotal%s+%d+%s+%d+%s+(%d+%.%d+)%%")
if coverage == nil then
    io.stderr:write("unable to locate total coverage\n")
    os.exit(2)
end

local numeric = tonumber(coverage)
if numeric < threshold then
    io.stderr:write(string.format("coverage %.2f%% is below %.2f%%\n", numeric, threshold))
    os.exit(1)
end

io.write(string.format("coverage %.2f%% meets %.2f%% threshold\n", numeric, threshold))
