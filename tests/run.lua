local Test = dofile("tests/testlib.lua")
local Manifest = dofile("scripts/manifest_lib.lua")

Test.case("manifest validates and orders Bootstrap first", function()
    local loaded = Manifest.load()
    Test.truthy(loaded.ok)
    local validated = Manifest.validate(loaded.value, { channel = "retail" })
    Test.truthy(validated.ok, validated.code)
    local ordered = Manifest.order(loaded.value, "retail")
    Test.truthy(ordered.ok)
    Test.equal("Bootstrap.lua", ordered.value[1])
end)

Test.case("manifest rejects duplicate paths", function()
    local manifest = {
        schemaVersion = 1,
        modules = {
            {
                path = "Bootstrap.lua",
                phase = "0",
                channels = { "retail" },
                after = {},
                devOnly = false,
            },
            {
                path = "Bootstrap.lua",
                phase = "0",
                channels = { "retail" },
                after = {},
                devOnly = false,
            },
        },
    }
    local validated = Manifest.validate(manifest, {
        channel = "retail",
        checkFiles = false,
        checkClassification = false,
    })
    Test.equal(false, validated.ok)
    Test.equal("duplicate_module_path", validated.code)
end)

Test.case("manifest rejects dependency cycles", function()
    local manifest = {
        schemaVersion = 1,
        modules = {
            {
                path = "Core/A.lua",
                phase = "0",
                channels = { "retail" },
                after = { "Core/B.lua" },
                devOnly = false,
            },
            {
                path = "Core/B.lua",
                phase = "0",
                channels = { "retail" },
                after = { "Core/A.lua" },
                devOnly = false,
            },
        },
    }
    local validated = Manifest.validate(manifest, {
        channel = "retail",
        checkFiles = false,
        checkClassification = false,
    })
    Test.equal(false, validated.ok)
    Test.equal("module_dependency_cycle", validated.code)
end)

Test.case("Bootstrap boots deterministic Phase 0 modules", function()
    rawset(_G, "Ki", nil)
    local Ki = dofile("Bootstrap.lua")
    dofile("Core/FeatureFlags.lua")
    dofile("Locales/Registry.lua")
    dofile("Locales/enUS.lua")
    dofile("Locales/zhCN.lua")

    local booted = Ki.boot()
    Test.truthy(booted.ok, booted.code)
    Test.equal("booted", Ki.getBootstrapState())

    local flags = Ki.getModule("Core.FeatureFlags").snapshot()
    for _, enabled in pairs(flags) do
        Test.equal(false, enabled)
    end

    local registry = Ki.getModule("Locales.Registry")
    Test.truthy(registry.validate().ok)
    local translated = registry.translate("zhCN", "ERROR_MISSING_TRANSLATION", { key = "X" })
    Test.truthy(translated.ok)
    Test.equal("缺少翻译：X", translated.value)

    local duplicateBoot = Ki.boot()
    Test.truthy(duplicateBoot.ok)
    Test.truthy(Ki.reset().ok)
    Test.equal("idle", Ki.getBootstrapState())
end)

Test.case("Bootstrap rejects duplicate module registration", function()
    rawset(_G, "Ki", nil)
    local Ki = dofile("Bootstrap.lua")
    local first = Ki.registerModule("Example", {}, function()
        return {}
    end)
    local second = Ki.registerModule("Example", {}, function()
        return {}
    end)
    Test.truthy(first.ok)
    Test.equal(false, second.ok)
    Test.equal("duplicate_module", second.code)
end)

Test.run()
