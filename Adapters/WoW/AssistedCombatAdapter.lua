local Ki = assert(
    rawget(_G, "Ki"),
    "Bootstrap.lua must load before Adapters/WoW/AssistedCombatAdapter.lua"
)

local registration = Ki.registerModule(
    "Adapters.WoW.AssistedCombatAdapter",
    { "Core.Result", "Core.SafeValue" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local SafeValue = dependencies["Core.SafeValue"]
        local AssistedCombatAdapter = {
            contractVersion = 1,
            clientGateVerified = false,
        }

        function AssistedCombatAdapter:isAvailable()
            if type(C_AssistedCombat) ~= "table" then
                return Result.ok(false)
            end
            return Result.ok(self.clientGateVerified)
        end

        function AssistedCombatAdapter:getNextSpell()
            return SafeValue.missing("assisted_combat_client_gate_unverified")
        end

        function AssistedCombatAdapter:getRotationSpellsForCatalogValidation()
            return SafeValue.missing("assisted_combat_client_gate_unverified")
        end

        return AssistedCombatAdapter
    end
)

assert(registration.ok, registration.code)
