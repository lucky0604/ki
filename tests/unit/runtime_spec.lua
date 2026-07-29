local loadAddon = dofile("tests/helpers/load_addon.lua")

describe("Production runtime skeleton", function()
    local Ki

    before_each(function()
        rawset(_G, "KiDB", nil)
        rawset(_G, "KiCharDB", nil)
        Ki = loadAddon()
    end)

    after_each(function()
        rawset(_G, "KiDB", nil)
        rawset(_G, "KiCharDB", nil)
    end)

    it("boots automatically and remains unavailable for unverified guidance", function()
        assert.are.equal("booted", Ki.getBootstrapState())
        local runtime = Ki.getModule("Adapters.WoW.Runtime")
        assert.is_not_nil(runtime)
        assert.are.equal("disabled", runtime:status().guidance.state)
        assert.are.equal("api_unavailable", runtime:status().guidance.reason)
        assert.are.equal("unverified", runtime:status().reviewDataGate)
    end)

    it("routes practice commands without enabling development simulation", function()
        local runtime = Ki.getModule("Adapters.WoW.Runtime")
        assert.is_true(runtime:command("practice start").ok)
        assert.are.equal("practice_active", runtime:status().practice.state)
        assert.is_true(runtime:command("practice stop").ok)
        assert.are.equal("dropped", runtime:status().practice.state)
        assert.are.equal("development_command_unavailable", runtime:command("simulate x").code)
        assert.are.equal("unknown_command", runtime:command("unknown").code)
    end)

    it("normalizes and stages SavedVariables with combat constraints", function()
        rawset(_G, "KiDB", {
            settings = { hudScale = 9, locale = "zhCN", hudLocked = false },
            history = { { id = "old" } },
        })
        local adapter = Ki.getModule("Adapters.WoW.SavedVariablesAdapter")
        assert.is_true(adapter:initialize().ok)
        local settings = adapter:getSettings().value
        assert.are.equal(1, settings.values.hudScale)
        assert.are.equal("zhCN", settings.values.locale)

        assert.is_true(adapter:stageSettings({ hudLocked = false }, true).ok)
        assert.is_true(adapter:flushToGlobals().ok)
        assert.is_true(rawget(_G, "KiDB").settings.values.hudLocked)
    end)
end)
