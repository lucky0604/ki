local loadAddon = dofile("tests/helpers/load_addon.lua")

describe("TraceImporter", function()
    local Ki

    before_each(function()
        Ki = loadAddon()
    end)

    it("normalizes time, deduplicates recommendations, and reports drops", function()
        local Importer = Ki.getModule("Simulator.TraceImporter")
        local imported = Importer.import({
            schemaVersion = 1,
            name = "fixture",
            sourceBuild = "offline-fixture",
            events = {
                { at = 10, type = "recommendation_sample", quality = "plain", value = 49020 },
                { at = 11, type = "recommendation_sample", quality = "plain", value = 49020 },
                { at = 12, type = "player_cast_succeeded", unit = "target", spellID = 49020 },
                { at = 13, type = "combat_started" },
                { at = 14, type = "combat_ended" },
            },
        })
        assert.is_true(imported.ok)
        assert.are.equal(3, #imported.value.scenario.events)
        assert.are.equal(0, imported.value.scenario.events[1].at)
        assert.are.equal(1, imported.value.report.dropped["recommendation_sample:duplicate"])
        assert.are.equal(
            1,
            imported.value.report.dropped["player_cast_succeeded:not_plain_player_cast"]
        )
    end)

    it("rejects secret payload leakage and unknown raw event types", function()
        local Importer = Ki.getModule("Simulator.TraceImporter")
        local leaked = Importer.import({
            schemaVersion = 1,
            sourceBuild = "fixture",
            events = {
                {
                    at = 1,
                    type = "recommendation_sample",
                    quality = "secret",
                    reason = "restricted",
                    value = 49020,
                },
            },
        })
        assert.are.equal("trace_secret_value_leak", leaked.code)

        local unknown = Importer.import({
            schemaVersion = 1,
            sourceBuild = "fixture",
            events = { { at = 1, type = "RECOMMEND" } },
        })
        assert.are.equal("invalid_raw_trace_event", unknown.code)
    end)
end)
