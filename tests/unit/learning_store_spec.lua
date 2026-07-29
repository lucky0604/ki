local loadAddon = dofile("tests/helpers/load_addon.lua")

describe("Learning and MemoryStore", function()
    local Ki

    before_each(function()
        Ki = loadAddon()
    end)

    it("keeps progression changes user-controlled", function()
        local Progression = Ki.getModule("Domain.Learning.Progression")
        local progression = Progression.new().value
        assert.are.equal("delayed_guidance", progression:suggestNext().value)
        assert.are.equal(
            "progression_mode_unavailable",
            progression:setFromUser("compact_guidance").code
        )
        assert.is_true(progression:setFromUser("review_only").ok)
    end)

    it("allows only one active validated training goal", function()
        local TrainingGoal = Ki.getModule("Domain.Learning.TrainingGoal")
        local lifecycle = TrainingGoal.newLifecycle()
        local activated = lifecycle:activate({
            id = "frost.resource_flow",
            kind = "practice",
            messageKey = "GOAL_RESOURCE_FLOW",
            parameterValues = { seconds = 5 },
            sourceInsightID = "frost.rune_cap",
            curriculumVersion = 1,
        })
        assert.is_true(activated.ok)
        assert.are.equal("frost.resource_flow", lifecycle:active().id)
        assert.is_true(lifecycle:complete("frost.resource_flow").ok)
        assert.is_nil(lifecycle:active())
        assert.are.equal(
            "invalid_training_goal",
            TrainingGoal.create({
                id = "bad",
                kind = "practice",
                messageKey = "localized text",
                curriculumVersion = 1,
            }).code
        )
    end)

    it("separates staged and durable data and can fail writes", function()
        local MemoryStore = Ki.getModule("Adapters.Fake.MemoryStore")
        local store = MemoryStore.new({ initial = { mode = "full" } })
        store:set("mode", "delayed")
        assert.are.equal("full", store:snapshot().durable.mode)
        assert.are.equal("delayed", store:snapshot().staged.mode)
        assert.are.equal("durable", store:commit().value)
        store:setWriteFailure(true)
        assert.are.equal("store_write_failed", store:set("mode", "review").code)
    end)
end)
