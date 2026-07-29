local loadAddon = dofile("tests/helpers/load_addon.lua")

describe("Phase 1 Core", function()
    local Ki

    before_each(function()
        Ki = loadAddon()
    end)

    it("keeps non-plain SafeValues opaque", function()
        local SafeValue = Ki.getModule("Core.SafeValue")
        assert.same({ kind = "plain", value = 42 }, SafeValue.plain(42))
        assert.same({ kind = "missing", reason = "nil_value" }, SafeValue.plain(nil))

        local secret = SafeValue.secret("restricted")
        assert.is_nil(secret.value)
        assert.is_false(SafeValue.get(secret).ok)
        assert.same({ kind = "secret", reason = "restricted" }, SafeValue.snapshot(secret))
    end)

    it("rejects illegal transitions and preserves deterministic traces", function()
        local StateMachine = Ki.getModule("Core.StateMachine")
        local created = StateMachine.new({
            initial = "idle",
            transitions = {
                idle = { start = { target = "active" } },
                active = { stop = { target = "idle" } },
            },
        })
        assert.is_true(created.ok)
        assert.are.equal("illegal_state_transition", created.value:send("stop").code)
        assert.is_true(created.value:send("start").ok)
        assert.same({
            state = "active",
            trace = { { from = "idle", event = "start", to = "active" } },
        }, created.value:snapshot())
    end)

    it("queues reentrant events and isolates handler errors", function()
        local EventBus = Ki.getModule("Core.EventBus")
        local bus = EventBus.new()
        local order = {}
        assert.is_true(bus:subscribe("APP_READY", function(payload)
            order[#order + 1] = "first:" .. payload.at
            bus:dispatch("CLOCK_TICK", { at = payload.at })
        end).ok)
        assert.is_true(bus:subscribe("CLOCK_TICK", function()
            order[#order + 1] = "tick"
        end).ok)
        assert.is_true(bus:subscribe("APP_READY", function()
            error("isolated")
        end).ok)

        assert.is_true(bus:dispatch("APP_READY", { at = 1 }).ok)
        assert.same({ "first:1", "tick" }, order)
        assert.are.equal("event_handler_failed", bus:getDiagnostics()[1].code)
        assert.are.equal("unknown_event_type", bus:dispatch("UNKNOWN", { at = 1 }).code)
    end)

    it("creates a new capability epoch only for material changes", function()
        local CapabilityEpoch = Ki.getModule("Core.CapabilityEpoch")
        local initial = {
            observedAt = 1,
            contextKey = "frost",
            assistedCombat = "available",
        }
        local created = CapabilityEpoch.new(initial)
        assert.is_true(created.ok)

        local unchanged = created.value:update({
            observedAt = 2,
            contextKey = "frost",
            assistedCombat = "available",
        })
        assert.is_false(unchanged.value.changed)

        local changed = created.value:update({
            observedAt = 3,
            contextKey = "frost",
            assistedCombat = "unavailable",
        })
        assert.is_true(changed.value.changed)
        assert.are.equal(2, changed.value.current.epoch)
        assert.are.equal(1, #created.value:snapshot().history)
    end)

    it("generates stable IDs and validates clocks", function()
        local IdGenerator = Ki.getModule("Core.IdGenerator")
        local Clock = Ki.getModule("Core.Clock")
        local ids = IdGenerator.new("segment", 3).value
        assert.are.equal("segment-4", ids:next())
        assert.is_true(Clock.validate({
            now = function()
                return 4
            end,
        }).ok)
        assert.is_false(Clock.validate({
            now = function()
                return -1
            end,
        }).ok)
    end)
end)
