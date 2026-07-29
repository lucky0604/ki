local loadAddon = dofile("tests/helpers/load_addon.lua")

describe("Practice sessions", function()
    local Ki

    before_each(function()
        Ki = loadAddon()
    end)

    it("merges combat separated by the grace window", function()
        local Manager = Ki.getModule("Domain.Sessions.PracticeSessionManager")
        local manager = Manager.new({ graceSeconds = 3, minimumSegmentSeconds = 1 }).value
        manager:start(0, "user")
        manager:onCombatStarted(1)
        manager:onCombatEnded(5)
        manager:onCombatStarted(7)
        manager:onCombatEnded(10)
        local summary = manager:stop(12, "manual").value
        assert.are.equal(1, #summary.segments)
        assert.are.equal(9, summary.segments[1].duration)
    end)

    it("drops short segments and finalizes idempotently", function()
        local Manager = Ki.getModule("Domain.Sessions.PracticeSessionManager")
        local manager = Manager.new({ minimumSegmentSeconds = 2 }).value
        manager:start(0, "user")
        manager:onCombatStarted(1)
        manager:onCombatEnded(2)
        local first = manager:stop(3, "manual")
        local second = manager:stop(4, "manual")
        assert.same(first.value, second.value)
        assert.are.equal("dropped", manager:snapshot().state)
        assert.are.equal(1, #first.value.droppedSegments)
    end)

    it("aborts on lifecycle interruption", function()
        local Manager = Ki.getModule("Domain.Sessions.PracticeSessionManager")
        local manager = Manager.new().value
        manager:start(1, "user")
        local aborted = manager:abort(2, "reload")
        assert.is_true(aborted.value.aborted)
        assert.are.equal("reload", aborted.value.reason)
    end)

    it("integrates intervals and tracks coverage without upgrading partial data", function()
        local Accumulator = Ki.getModule("Domain.Sessions.Accumulator")
        local accumulator = Accumulator.new()
        accumulator:startInterval("rune_cap", 0)
        accumulator:observe("rune_cap", 1, 0, "complete")
        accumulator:observe("rune_cap", nil, 5, "partial", "secret")
        accumulator:stopInterval("rune_cap", 8)
        local result = accumulator:finalize(10)
        assert.are.equal(8, result.value.rune_cap.seconds)
        assert.are.equal(5, result.value.rune_cap.availableSeconds)
        assert.are.equal(5, result.value.rune_cap.unavailableSeconds)
        assert.are.equal(1, result.value.rune_cap.droppedSampleCount)
        assert.same(result.value, accumulator:finalize(11).value)
    end)
end)
