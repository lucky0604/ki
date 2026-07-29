local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Adapters/WoW/CapabilityProbe.lua")

local registration = Ki.registerModule(
    "Adapters.WoW.CapabilityProbe",
    { "Core.Capabilities", "Adapters.WoW.AssistedCombatAdapter" },
    function(dependencies)
        local Capabilities = dependencies["Core.Capabilities"]
        local Assisted = dependencies["Adapters.WoW.AssistedCombatAdapter"]
        local CapabilityProbe = { contractVersion = 1 }

        function CapabilityProbe:probe(at, contextKey)
            local assisted = Assisted:isAvailable()
            return Capabilities.normalize({
                observedAt = at,
                contextKey = contextKey,
                assistedCombat = assisted.ok and assisted.value and "available" or "unavailable",
                playerPower = type(UnitPower) == "function" and "partial" or "unavailable",
                runeState = type(GetRuneCooldown) == "function" and "partial" or "unavailable",
                playerCastEvents = "unknown",
                spellInfo = type(C_Spell) == "table" and "partial" or "unavailable",
                keybindLookup = type(GetBindingKey) == "function" and "partial" or "unavailable",
                durationObject = "unknown",
            })
        end

        return CapabilityProbe
    end
)

assert(registration.ok, registration.code)
