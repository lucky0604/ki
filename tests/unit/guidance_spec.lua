local loadAddon = dofile("tests/helpers/load_addon.lua")

describe("GuidanceService", function()
    local Ki
    local SafeValue
    local GuidanceService

    before_each(function()
        Ki = loadAddon()
        SafeValue = Ki.getModule("Core.SafeValue")
        GuidanceService = Ki.getModule("Domain.Guidance.GuidanceService")
    end)

    it("shows full guidance immediately", function()
        local service = GuidanceService.new({ mode = "full" }).value
        local observed = service:observe(SafeValue.plain(49020), 1)
        assert.is_true(observed.ok)
        assert.are.equal("visible", observed.value.state)
        assert.are.equal(49020, observed.value.recommendationSpellID)
    end)

    it("delays a stable recommendation and resets when it changes", function()
        local service = GuidanceService.new({ mode = "delayed", delaySeconds = 0.5 }).value
        service:observe(SafeValue.plain(49020), 1)
        assert.are.equal("delay_timer", service:tick(1.49).value.state)
        service:observe(SafeValue.plain(49184), 1.5)
        assert.are.equal("delay_timer", service:tick(1.99).value.state)
        local visible = service:tick(2)
        assert.are.equal("visible", visible.value.state)
        assert.are.equal(49184, visible.value.recommendationSpellID)
    end)

    it("supports user rescue but rejects automatic rescue", function()
        local service = GuidanceService.new({ mode = "delayed", delaySeconds = 10 }).value
        service:observe(SafeValue.plain(49020), 1)
        assert.are.equal(
            "rescue_requires_user_action",
            service:requestRescue(1.1, "automatic").code
        )
        assert.are.equal("manual_rescue", service:requestRescue(1.2, "user").value.reason)
    end)

    it("degrades for unavailable and secret recommendations", function()
        local service = GuidanceService.new({ mode = "full" }).value
        service:observe(SafeValue.secret("restricted"), 1)
        assert.are.equal("waiting", service:snapshot().state)
        assert.is_nil(service:snapshot().candidateSpellID)

        service:setAvailability(false, 2)
        assert.are.equal("disabled", service:snapshot().state)
        assert.are.equal("api_unavailable", service:snapshot().reason)
    end)

    it("keeps review-only disabled", function()
        local service = GuidanceService.new({ mode = "review_only" }).value
        service:observe(SafeValue.plain(49020), 1)
        assert.are.equal("disabled", service:snapshot().state)
        assert.are.equal("review_only", service:snapshot().reason)
    end)

    it("bounds and deduplicates history", function()
        local History = Ki.getModule("Domain.Guidance.GuidanceHistory")
        local history = History.new(2).value
        assert.is_true(history:append({ at = 1, state = "waiting", reason = "x" }).value)
        assert.is_false(history:append({ at = 2, state = "waiting", reason = "x" }).value)
        history:append({ at = 3, state = "visible", spellID = 1 })
        history:append({ at = 4, state = "waiting", reason = "y" })
        assert.are.equal(2, #history:snapshot())
        assert.are.equal(3, history:snapshot()[1].at)
    end)
end)
