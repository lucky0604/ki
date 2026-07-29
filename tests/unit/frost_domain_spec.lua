local loadAddon = dofile("tests/helpers/load_addon.lua")

local function runes(ready)
    local values = {}
    for index = 1, 6 do
        values[index] = { ready = ready }
    end
    return values
end

describe("Frost DK offline domain", function()
    local Ki

    before_each(function()
        Ki = loadAddon()
    end)

    it("uses semantic spell keys and bounds unknown casts", function()
        local Catalog = Ki.getModule("Classes.DeathKnight.Frost.SpellCatalog")
        assert.are.equal("obliterate", Catalog.normalize(49020).value.key)
        assert.are.equal("override", Catalog.normalize(999, { [999] = 49020 }).value.status)
        assert.are.equal("unknown", Catalog.normalize(1).value.status)

        local Timeline = Ki.getModule("Classes.DeathKnight.Frost.Timeline")
        local timeline = Timeline.new(2).value
        timeline:record(1, 49020, "segment-1")
        timeline:record(2, 49143, "segment-1")
        timeline:record(3, 196770, "segment-1")
        timeline:record(4, 1, "segment-1")
        assert.are.equal(2, #timeline:snapshot().events)
        assert.are.equal(1, timeline:snapshot().unknownCounts[1])
    end)

    it("integrates rune-cap time and applies the 95 percent coverage boundary", function()
        local Metrics = Ki.getModule("Classes.DeathKnight.Frost.Metrics")
        local metric = Metrics.new().value
        metric:observe(0, runes(true), "complete")
        metric:observe(5, runes(false), "complete")
        metric:observe(10, nil, "partial", "secret")
        metric:observe(11, runes(true), "complete")
        local finalized = metric:finalize(20, 20)
        assert.is_true(finalized.ok)
        assert.are.equal(14, finalized.value.value)
        assert.are.equal(0.95, finalized.value.quality.coverageRatio)
        assert.are.equal("complete", finalized.value.quality.state)
        assert.same(finalized.value, metric:finalize(21, 20).value)
    end)

    it("does not emit an insight before the real-data gate is verified", function()
        local Insights = Ki.getModule("Classes.DeathKnight.Frost.Insights")
        local metric = {
            key = "rune_cap_seconds",
            value = 8,
            quality = { state = "complete", coverageRatio = 1 },
        }
        local practice = { duration = 60, segments = { {} } }
        local blocked = Insights.generate(metric, practice)
        assert.is_nil(blocked.value.insight)
        assert.are.equal("review_data_gate_not_verified", blocked.value.reason)

        local generated = Insights.generate(metric, practice, { gateVerified = true })
        assert.are.equal("frost.rune_cap", generated.value.insight.id)
        assert.are.equal(1, #generated.value.insight.limitationKeys)
    end)

    it("selects at most one stable training goal", function()
        local Goals = Ki.getModule("Classes.DeathKnight.Frost.Goals")
        local selected = Goals.select({ practiceGoalID = "frost.resource_flow" }, true)
        assert.are.equal("frost.resource_flow", selected.value.id)
        assert.are.equal("frost.practice_basics", Goals.select(nil, true).value.id)
        assert.is_nil(Goals.select(nil, false).value)
        assert.are.equal("unknown_frost_goal", Goals.get("unknown").code)
    end)

    it("keeps bilingual Frost content complete", function()
        local registry = Ki.getModule("Locales.Registry")
        assert.is_true(registry.validate().ok)
        local translated = registry.translate("zhCN", "FROST_INSIGHT_RUNE_CAP", { seconds = "5.0" })
        assert.is_true(translated.ok)
        assert.matches("5.0", translated.value)
        assert.are.equal(251, Ki.getModule("Classes.DeathKnight.Frost.Module").specID)
    end)
end)
