local Manifest = dofile("scripts/manifest_lib.lua")

describe("module manifest", function()
    it("validates every production module", function()
        local loaded = Manifest.load()
        assert.is_true(loaded.ok)
        local validated = Manifest.validate(loaded.value, { channel = "retail" })
        assert.is_true(validated.ok)
    end)

    it("renders a token-free TOC", function()
        local loaded = assert(Manifest.load().value)
        local rendered = Manifest.renderToc(loaded, {
            channel = "retail",
            interface = "120007",
            version = "test",
        })
        assert.is_true(rendered.ok)
        assert.is_nil(string.match(rendered.value, "@[A-Z_]+@"))
        assert.is_truthy(string.find(rendered.value, "Bootstrap.lua", 1, true))
    end)
end)
