local Manifest = dofile("scripts/manifest_lib.lua")

rawset(_G, "Ki", nil)
local Ki = dofile("Bootstrap.lua")
local manifest = assert(Manifest.load().value)
local ordered = assert(Manifest.order(manifest, "i0").value)
for _, path in ipairs(ordered) do
    if path ~= "Bootstrap.lua" then
        dofile(path)
    end
end
local booted = Ki.boot({ source = "simulation" })
assert(booted.ok, booted.code)

local catalog = dofile("config/scenarios/catalog.lua")
local Runner = Ki.getModule("Simulator.ScenarioRunner")
for _, scenario in ipairs(catalog) do
    local result = Runner.run(scenario)
    if not result.ok then
        local difference = result.details and result.details.firstDifference or result.code
        io.stderr:write(
            string.format("scenario failed: %s (%s)\n", scenario.name, tostring(difference))
        )
        os.exit(1)
    end
end

io.write(string.format("%d scenarios passed\n", #catalog))
