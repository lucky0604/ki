local loadAddon = dofile("tests/helpers/load_addon.lua")

describe("Offline presentation contracts", function()
    local Ki

    before_each(function()
        Ki = loadAddon()
    end)

    it("builds a serializable HUD view model without WoW values", function()
        local Presenter = Ki.getModule("Presentation.HudPresenter")
        local result = Presenter.present({
            guidance = {
                state = "visible",
                mode = "delayed",
                reason = "delay_elapsed",
            },
            spell = {
                key = "obliterate",
                name = "Obliterate",
                icon = 123,
                keybind = "3",
                bindingID = "recommendation:49020",
            },
            runes = {
                state = "plain",
                slots = {
                    { state = "ready" },
                    { state = "ready" },
                    { state = "cooldown" },
                    { state = "cooldown" },
                    { state = "ready" },
                    { state = "ready" },
                },
            },
            runicPower = { state = "display_only", bindingID = "runic_power:player" },
            cast = { state = "unavailable" },
            highContrast = true,
            motion = "reduced",
        })
        assert.is_true(result.ok)
        assert.are.equal("visible", result.value.recommendation.state)
        assert.are.equal("runic_power:player", result.value.runicPower.bindingID)
        assert.is_true(result.value.accessibility.highContrast)
        assert.are.equal("reduced", result.value.accessibility.motion)
    end)

    it("rejects secret or opaque values in view models", function()
        local ViewModels = Ki.getModule("Presentation.ViewModels")
        assert.are.equal(
            "unsafe_view_model_value",
            ViewModels.validate({ recommendation = { kind = "secret", reason = "x" } }).code
        )
        assert.are.equal(
            "unsafe_view_model_value",
            ViewModels.validate({ resource = { opaqueValue = {} } }).code
        )
    end)

    it("presents one localized insight and one next-practice action", function()
        local Presenter = Ki.getModule("Presentation.ReviewPresenter")
        local Goals = Ki.getModule("Classes.DeathKnight.Frost.Goals")
        local goal = Goals.get("frost.resource_flow").value
        local result = Presenter.present({
            locale = "zhCN",
            summary = {
                duration = 60,
                segmentCount = 2,
                dataQuality = { state = "complete", coverageRatio = 1 },
            },
            insight = {
                id = "frost.rune_cap",
                kind = "observation",
                confidence = "high",
                messageKey = "FROST_INSIGHT_RUNE_CAP",
                evidence = { value = 8 },
                limitationKeys = { "FROST_LIMITATION_CONTEXT" },
            },
            goal = goal,
        })
        assert.is_true(result.ok)
        assert.matches("8.0", result.value.primaryInsight.fact)
        assert.are.equal(1, #result.value.limitations)
        assert.are.equal("frost.resource_flow", result.value.actions.nextPractice.id)
        assert.is_nil(result.value.score)
    end)

    it("maps onboarding choices without changing feature flags", function()
        local Presenter = Ki.getModule("Presentation.OnboardingPresenter")
        local quick = Presenter.settingsFor("quick_start").value
        local learn = Presenter.settingsFor("learn_class").value
        local hud = Presenter.settingsFor("hud_only").value
        assert.are.equal("full", quick.guidanceMode)
        assert.is_true(learn.showTeachingCards)
        assert.are.equal("review_only", hud.guidanceMode)
        for _, settings in ipairs({ quick, learn, hud }) do
            assert.is_nil(settings.runeCapMetric)
            assert.is_nil(settings.runicPowerMetric)
            assert.is_nil(settings.automaticRescue)
        end
    end)

    it("normalizes settings and enforces combat editing constraints", function()
        local Schema = Ki.getModule("UI.Settings.SettingsSchema")
        local normalized = Schema.normalize({
            guidanceMode = "compact",
            hudScale = 5,
            hudLocked = false,
            locale = "zhCN",
        }, true).value
        assert.are.equal("full", normalized.values.guidanceMode)
        assert.are.equal(1, normalized.values.hudScale)
        assert.is_true(normalized.values.hudLocked)
        assert.are.equal("zhCN", normalized.values.locale)
        assert.are.equal("invalid_enum", normalized.corrections.guidanceMode)
        assert.are.equal("out_of_range", normalized.corrections.hudScale)
        assert.are.equal("combat_locked", normalized.corrections.hudLocked)
    end)
end)
