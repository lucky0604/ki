local Manifest = dofile("scripts/manifest_lib.lua")

local function fail(code, message, exitCode)
    io.stderr:write(code .. ": " .. message .. "\n")
    os.exit(exitCode)
end

local scenarioName = nil
local outputFormat = "summary"
local index = 1
while index <= #arg do
    if arg[index] == "--scenario" then
        scenarioName = arg[index + 1]
        index = index + 2
    elseif arg[index] == "--format" then
        outputFormat = arg[index + 1] or "summary"
        index = index + 2
    else
        fail("invalid_argument", tostring(arg[index]), 2)
    end
end

if scenarioName == nil or scenarioName == "" then
    fail("missing_scenario", "use --scenario <name>", 2)
end
if outputFormat ~= "summary" and outputFormat ~= "snapshot" then
    fail("invalid_format", outputFormat, 2)
end

rawset(_G, "Ki", nil)
local Ki = dofile("Bootstrap.lua")
local manifest = Manifest.load()
if not manifest.ok then
    fail(manifest.code, "unable to load module manifest", 3)
end
local ordered = Manifest.order(manifest.value, "i0")
if not ordered.ok then
    fail(ordered.code, "unable to order development modules", 3)
end
for _, path in ipairs(ordered.value) do
    if path ~= "Bootstrap.lua" then
        dofile(path)
    end
end
local booted = Ki.boot({ source = "simulation" })
if not booted.ok then
    fail(booted.code, "unable to boot simulation world", 3)
end

local selected = nil
for _, scenario in ipairs(dofile("config/scenarios/catalog.lua")) do
    if scenario.name == scenarioName then
        selected = scenario
        break
    end
end
if selected == nil then
    fail("unknown_scenario", scenarioName, 2)
end

local result = Ki.getModule("Simulator.ScenarioRunner").run(selected)
if not result.ok then
    local difference = result.details and result.details.firstDifference or result.code
    fail(result.code, tostring(difference), result.code == "scenario_assertion_failed" and 4 or 3)
end

if outputFormat == "snapshot" then
    io.write(result.value.snapshot .. "\n")
else
    io.write(
        string.format(
            "ok scenario=%s source=simulation clock=%.3f guidance=%s practice=%s\n",
            scenarioName,
            result.value.finalState.clock,
            result.value.finalState.guidance.state,
            result.value.finalState.practice.state
        )
    )
end
