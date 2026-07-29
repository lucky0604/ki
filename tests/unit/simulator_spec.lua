local loadAddon = dofile("tests/helpers/load_addon.lua")
local catalog = dofile("config/scenarios/catalog.lua")

describe("Offline Simulator", function()
    local Ki

    before_each(function()
        Ki = loadAddon()
    end)

    it("runs timers deterministically and supports cancellation", function()
        local FakeClock = Ki.getModule("Simulator.FakeClock")
        local clock = FakeClock.new().value
        local order = {}
        clock:schedule(1, function()
            order[#order + 1] = "first"
        end)
        local cancelled = clock:schedule(1, function()
            order[#order + 1] = "cancelled"
        end).value
        clock:schedule(1, function()
            order[#order + 1] = "third"
        end)
        cancelled.cancel()
        assert.is_true(clock:advanceTo(1).ok)
        assert.same({ "first", "third" }, order)
        assert.are.equal(0, clock:pendingCount())
        assert.are.equal("fake_clock_cannot_reverse", clock:advanceTo(0).code)
    end)

    it("rejects schema typos and secret payload leakage", function()
        local Validator = Ki.getModule("Simulator.ScenarioValidator")
        local invalidField = {
            schemaVersion = 1,
            name = "bad",
            source = "synthetic",
            config = {},
            events = {},
            expected = {},
            typo = true,
        }
        assert.are.equal("unknown_scenario_field", Validator.validate(invalidField).code)

        local leaked = {
            schemaVersion = 1,
            name = "leaked",
            source = "synthetic",
            config = {},
            events = {
                {
                    at = 1,
                    type = "RECOMMENDATION_CHANGED",
                    recommendation = { kind = "secret", reason = "restricted", value = 42 },
                },
            },
            expected = {},
        }
        assert.are.equal("invalid_scenario_event_payload", Validator.validate(leaked).code)
    end)

    it("runs the 20-scenario baseline", function()
        local Runner = Ki.getModule("Simulator.ScenarioRunner")
        assert.are.equal(20, #catalog)
        local names = {}
        for _, scenario in ipairs(catalog) do
            assert.is_nil(names[scenario.name], scenario.name)
            names[scenario.name] = true
            local result = Runner.run(scenario)
            assert.is_true(result.ok, scenario.name .. ": " .. tostring(result.code))
            assert.are.equal("simulation", result.value.source)
        end
    end)

    it("replays the same scenario 100 times identically", function()
        local Runner = Ki.getModule("Simulator.ScenarioRunner")
        local expected = Runner.run(catalog[2]).value.snapshot
        for _ = 1, 100 do
            assert.are.equal(expected, Runner.run(catalog[2]).value.snapshot)
        end
    end)

    it("reports the first assertion difference", function()
        local Runner = Ki.getModule("Simulator.ScenarioRunner")
        local scenario = {
            schemaVersion = 1,
            name = "expected_failure",
            source = "synthetic",
            config = {},
            events = {},
            expected = { finalState = { guidance = { state = "visible" } } },
        }
        local result = Runner.run(scenario)
        assert.are.equal("scenario_assertion_failed", result.code)
        assert.are.equal("$.guidance.state", result.details.firstDifference)
    end)
end)
