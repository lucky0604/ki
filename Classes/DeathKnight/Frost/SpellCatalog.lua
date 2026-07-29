local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Frost/SpellCatalog.lua")

local registration = Ki.registerModule(
    "Classes.DeathKnight.Frost.SpellCatalog",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local SpellCatalog = { version = 1 }

        local entries = {
            obliterate = {
                key = "obliterate",
                spellID = 49020,
                category = "rune_spender",
                teach = true,
                timeline = true,
                catalogVersion = 1,
            },
            frost_strike = {
                key = "frost_strike",
                spellID = 49143,
                category = "runic_power_spender",
                teach = true,
                timeline = true,
                catalogVersion = 1,
            },
            remorseless_winter = {
                key = "remorseless_winter",
                spellID = 196770,
                category = "representative_damage",
                teach = true,
                timeline = true,
                catalogVersion = 1,
            },
        }

        local bySpellID = {}
        for key, entry in pairs(entries) do
            bySpellID[entry.spellID] = key
        end

        function SpellCatalog.get(key)
            return entries[key]
        end

        function SpellCatalog.normalize(spellID, overrideMap)
            if type(spellID) ~= "number" then
                return Result.err("invalid_spell_id")
            end
            local normalized = overrideMap and overrideMap[spellID] or spellID
            local key = bySpellID[normalized]
            if key == nil then
                return Result.ok({ status = "unknown", spellID = spellID })
            end
            return Result.ok({
                status = normalized == spellID and "exact" or "override",
                spellID = normalized,
                key = key,
            })
        end

        function SpellCatalog.validate(adapterResults, clientBuild)
            if type(adapterResults) ~= "table" or type(clientBuild) ~= "string" then
                return Result.err("invalid_catalog_validation")
            end
            local validated = {}
            for key, entry in pairs(entries) do
                local available = adapterResults[entry.spellID] == true
                validated[key] = {
                    available = available,
                    verifiedBuild = available and clientBuild or nil,
                    reason = available and nil or "spell_unverified",
                }
            end
            return Result.ok(validated)
        end

        function SpellCatalog.snapshot()
            local copy = {}
            for key, entry in pairs(entries) do
                copy[key] = {
                    key = entry.key,
                    spellID = entry.spellID,
                    category = entry.category,
                    teach = entry.teach,
                    timeline = entry.timeline,
                    catalogVersion = entry.catalogVersion,
                }
            end
            return copy
        end

        return SpellCatalog
    end
)

assert(registration.ok, registration.code)
