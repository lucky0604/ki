local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Adapters/WoW/SpellAdapter.lua")

local registration = Ki.registerModule(
    "Adapters.WoW.SpellAdapter",
    { "Core.SafeValue", "Adapters.WoW.AdapterUtils" },
    function(dependencies)
        local SafeValue = dependencies["Core.SafeValue"]
        local Utils = dependencies["Adapters.WoW.AdapterUtils"]
        local SpellAdapter = { contractVersion = 1 }

        function SpellAdapter:getSpellInfo(spellID)
            if type(spellID) ~= "number" then
                return SafeValue.error("invalid_spell_id")
            end
            if type(C_Spell) ~= "table" or type(C_Spell.GetSpellInfo) ~= "function" then
                return SafeValue.missing("spell_api_unavailable")
            end
            return Utils.read(function()
                local info = C_Spell.GetSpellInfo(spellID)
                if info == nil or Utils.isSecret(info) then
                    return info
                end
                if Utils.isSecret(info.name) or Utils.isSecret(info.iconID) then
                    return nil
                end
                return {
                    name = info.name,
                    iconID = info.iconID,
                    castTime = info.castTime,
                    minRange = info.minRange,
                    maxRange = info.maxRange,
                    spellID = info.spellID,
                }
            end, "unknown_spell")
        end

        return SpellAdapter
    end
)

assert(registration.ok, registration.code)
