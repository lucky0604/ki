describe("Phase 0 Bootstrap", function()
    before_each(function()
        rawset(_G, "Ki", nil)
    end)

    it("loads, validates locales, and keeps flags disabled", function()
        local Ki = dofile("Bootstrap.lua")
        dofile("Core/FeatureFlags.lua")
        dofile("Locales/Registry.lua")
        dofile("Locales/enUS.lua")
        dofile("Locales/zhCN.lua")

        local booted = Ki.boot()
        assert.is_true(booted.ok)
        assert.is_true(Ki.getModule("Locales.Registry").validate().ok)

        for _, enabled in pairs(Ki.getModule("Core.FeatureFlags").snapshot()) do
            assert.is_false(enabled)
        end
    end)

    it("rejects duplicate module names", function()
        local Ki = dofile("Bootstrap.lua")
        assert.is_true(Ki.registerModule("Example", {}, function()
            return {}
        end).ok)
        local duplicate = Ki.registerModule("Example", {}, function()
            return {}
        end)
        assert.is_false(duplicate.ok)
        assert.are.equal("duplicate_module", duplicate.code)
    end)

    it("rejects invalid module definitions", function()
        local Ki = dofile("Bootstrap.lua")
        assert.are.equal(
            "invalid_module_name",
            Ki.registerModule("", {}, function()
                return {}
            end).code
        )
        assert.are.equal(
            "invalid_module_dependencies",
            Ki.registerModule("A", nil, function()
                return {}
            end).code
        )
        assert.are.equal("invalid_module_factory", Ki.registerModule("A", {}, nil).code)
    end)

    it("rolls back missing, failed, and nil module initialization", function()
        local Ki = dofile("Bootstrap.lua")
        assert.is_true(Ki.registerModule("Missing", { "Unknown" }, function()
            return {}
        end).ok)
        local missing = Ki.boot()
        assert.is_false(missing.ok)
        assert.are.equal("missing_module_dependency", missing.code)
        assert.are.equal("idle", Ki.getBootstrapState())
        assert.are.equal(1, #Ki.getDiagnostics())

        rawset(_G, "Ki", nil)
        Ki = dofile("Bootstrap.lua")
        Ki.registerModule("Failed", {}, function()
            error("expected")
        end)
        assert.are.equal("module_initialization_failed", Ki.boot().code)

        rawset(_G, "Ki", nil)
        Ki = dofile("Bootstrap.lua")
        Ki.registerModule("Nil", {}, function()
            return nil
        end)
        assert.are.equal("module_returned_nil", Ki.boot().code)
    end)

    it("calls module reset in reverse order", function()
        local Ki = dofile("Bootstrap.lua")
        local resets = {}
        Ki.registerModule("First", {}, function()
            return {
                reset = function()
                    resets[#resets + 1] = "First"
                end,
            }
        end)
        Ki.registerModule("Second", { "First" }, function()
            return {
                reset = function()
                    resets[#resets + 1] = "Second"
                end,
            }
        end)
        assert.is_true(Ki.boot().ok)
        assert.is_true(Ki.reset().ok)
        assert.same({ "Second", "First" }, resets)
    end)

    it("returns stable feature flag errors", function()
        local Ki = dofile("Bootstrap.lua")
        dofile("Core/FeatureFlags.lua")
        assert.is_true(Ki.boot().ok)
        assert.is_false(Ki.getModule("Core.FeatureFlags").get("unknown").ok)
        assert.is_false(Ki.getModule("Core.FeatureFlags").get("automaticRescue").value)
    end)
end)
