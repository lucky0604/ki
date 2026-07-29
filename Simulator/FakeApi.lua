local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Simulator/FakeApi.lua")

local registration = Ki.registerModule(
    "Simulator.FakeApi",
    { "Core.Result", "Core.SafeValue", "Core.Capabilities" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local SafeValue = dependencies["Core.SafeValue"]
        local Capabilities = dependencies["Core.Capabilities"]
        local FakeApi = {}

        local safeMethods = {
            nextSpell = true,
            spellInfo = true,
            binding = true,
            runicPower = true,
            runeStates = true,
        }

        function FakeApi.new(options)
            options = options or {}
            local values = {
                nextSpell = SafeValue.missing("not_configured"),
                spellInfo = SafeValue.missing("not_configured"),
                binding = SafeValue.missing("not_configured"),
                runicPower = SafeValue.missing("not_configured"),
                runeStates = SafeValue.missing("not_configured"),
            }
            local capabilityResult = Capabilities.normalize(options.capabilities or {
                observedAt = 0,
                contextKey = "fake",
            })
            if not capabilityResult.ok then
                return capabilityResult
            end
            local capabilities = capabilityResult.value
            local stageSaveFailure = false
            local api = {}

            function api:set(method, safeValue)
                if not safeMethods[method] then
                    return Result.err("unknown_fake_api_method", { method = method })
                end
                if not SafeValue.is(safeValue) then
                    return Result.err("invalid_fake_api_value", { method = method })
                end
                values[method] = SafeValue.snapshot(safeValue)
                return Result.ok(true)
            end

            function api:setCapabilities(candidate)
                local normalized = Capabilities.normalize(candidate)
                if not normalized.ok then
                    return normalized
                end
                capabilities = normalized.value
                return Result.ok(capabilities)
            end

            function api:isAssistedCombatAvailable()
                return Result.ok(capabilities.assistedCombat == "available")
            end

            function api:getNextSpell()
                return SafeValue.snapshot(values.nextSpell)
            end

            function api:getSpellInfo()
                return SafeValue.snapshot(values.spellInfo)
            end

            function api:getBinding()
                return SafeValue.snapshot(values.binding)
            end

            function api:getRunicPower()
                return SafeValue.snapshot(values.runicPower)
            end

            function api:getRuneStates()
                return SafeValue.snapshot(values.runeStates)
            end

            function api:getCapabilitySet()
                return capabilities
            end

            function api:setStageSaveFailure(enabled)
                stageSaveFailure = enabled == true
            end

            function api:stageSave()
                if stageSaveFailure then
                    return Result.err("fake_stage_save_failed")
                end
                return Result.ok("staged")
            end

            return Result.ok(api)
        end

        return FakeApi
    end
)

assert(registration.ok, registration.code)
