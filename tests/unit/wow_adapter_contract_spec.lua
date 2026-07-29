local loadAddon = dofile("tests/helpers/load_addon.lua")

local globals = {
    "C_AssistedCombat",
    "C_Spell",
    "Enum",
    "GetBindingKey",
    "GetLocale",
    "GetRuneCooldown",
    "GetTime",
    "UnitPower",
    "UnitPowerMax",
    "issecretvalue",
    "issecrettable",
}

describe("WoW Adapter offline contracts", function()
    local Ki

    before_each(function()
        for _, name in ipairs(globals) do
            rawset(_G, name, nil)
        end
        Ki = loadAddon()
    end)

    after_each(function()
        for _, name in ipairs(globals) do
            rawset(_G, name, nil)
        end
    end)

    it("falls back safely when client APIs are absent", function()
        assert.are.equal(0, Ki.getModule("Adapters.WoW.ClockAdapter"):now())
        assert.are.equal("enUS", Ki.getModule("Adapters.WoW.LocaleAdapter"):get().value)
        assert.are.equal(
            "spell_api_unavailable",
            Ki.getModule("Adapters.WoW.SpellAdapter"):getSpellInfo(49020).reason
        )
        assert.are.equal(
            "assisted_combat_client_gate_unverified",
            Ki.getModule("Adapters.WoW.AssistedCombatAdapter"):getNextSpell().reason
        )
    end)

    it("wraps plain resource, rune, spell, locale, and binding values", function()
        rawset(_G, "issecretvalue", function()
            return false
        end)
        rawset(_G, "issecrettable", function()
            return false
        end)
        rawset(_G, "Enum", { PowerType = { RunicPower = 6 } })
        rawset(_G, "UnitPower", function()
            return 80
        end)
        rawset(_G, "UnitPowerMax", function()
            return 100
        end)
        rawset(_G, "GetRuneCooldown", function(index)
            return index, 10, index % 2 == 0
        end)
        rawset(_G, "C_Spell", {
            GetSpellInfo = function(spellID)
                return {
                    name = "Spell",
                    iconID = 123,
                    castTime = 0,
                    minRange = 0,
                    maxRange = 5,
                    spellID = spellID,
                }
            end,
        })
        rawset(_G, "GetLocale", function()
            return "zhCN"
        end)
        rawset(_G, "GetBindingKey", function()
            return "3", "SHIFT-3"
        end)

        assert.are.equal(
            80,
            Ki.getModule("Adapters.WoW.ResourceAdapter"):getRunicPower().value.current
        )
        assert.are.equal(6, #Ki.getModule("Adapters.WoW.RuneAdapter"):getRuneStates().value)
        assert.are.equal(
            "Spell",
            Ki.getModule("Adapters.WoW.SpellAdapter"):getSpellInfo(49020).value.name
        )
        assert.are.equal("zhCN", Ki.getModule("Adapters.WoW.LocaleAdapter"):get().value)
        assert.are.equal(
            "multiple",
            Ki.getModule("Adapters.WoW.BindingAdapter"):get("SPELL Test").value.state
        )
    end)

    it("drops secret values at the adapter boundary", function()
        rawset(_G, "issecretvalue", function(value)
            return value == 99
        end)
        rawset(_G, "Enum", { PowerType = { RunicPower = 6 } })
        rawset(_G, "UnitPower", function()
            return 99
        end)
        rawset(_G, "UnitPowerMax", function()
            return 100
        end)
        local result = Ki.getModule("Adapters.WoW.ResourceAdapter"):getRunicPower()
        assert.are.equal("secret", result.kind)
        assert.is_nil(result.value)
    end)

    it("marks static API presence as partial until real-client verification", function()
        rawset(_G, "UnitPower", function()
            return 1
        end)
        rawset(_G, "GetRuneCooldown", function()
            return 0, 0, true
        end)
        rawset(_G, "C_Spell", {})
        rawset(_G, "GetBindingKey", function()
            return nil
        end)
        rawset(_G, "C_AssistedCombat", {})
        local capability = Ki.getModule("Adapters.WoW.CapabilityProbe"):probe(1, "offline").value
        assert.are.equal("partial", capability.playerPower)
        assert.are.equal("partial", capability.runeState)
        assert.are.equal("unavailable", capability.assistedCombat)
    end)
end)
