local Ki = assert(
    rawget(_G, "Ki"),
    "Bootstrap.lua must load before Adapters/WoW/SavedVariablesAdapter.lua"
)

local registration = Ki.registerModule(
    "Adapters.WoW.SavedVariablesAdapter",
    { "Core.Result", "UI.Settings.SettingsSchema" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local SettingsSchema = dependencies["UI.Settings.SettingsSchema"]
        local SavedVariablesAdapter = { contractVersion = 1 }
        local staged = nil

        local function copy(value)
            if type(value) ~= "table" then
                return value
            end
            local result = {}
            for key, child in pairs(value) do
                result[key] = copy(child)
            end
            return result
        end

        function SavedVariablesAdapter:initialize()
            local account = rawget(_G, "KiDB")
            if type(account) ~= "table" then
                account = { schemaVersion = 1 }
                rawset(_G, "KiDB", account)
            end
            local character = rawget(_G, "KiCharDB")
            if type(character) ~= "table" then
                character = { schemaVersion = 1 }
                rawset(_G, "KiCharDB", character)
            end
            local normalized = SettingsSchema.migrate(account.settings)
            if not normalized.ok then
                return normalized
            end
            staged = {
                account = {
                    schemaVersion = 1,
                    settings = normalized.value,
                    history = type(account.history) == "table" and copy(account.history) or {},
                },
                character = {
                    schemaVersion = 1,
                    progression = type(character.progression) == "table" and copy(
                        character.progression
                    ) or nil,
                },
            }
            return Result.ok(copy(staged))
        end

        function SavedVariablesAdapter:getSettings()
            if staged == nil then
                return Result.err("saved_variables_not_initialized")
            end
            return Result.ok(copy(staged.account.settings))
        end

        function SavedVariablesAdapter:stageSettings(values, inCombat)
            if staged == nil then
                return Result.err("saved_variables_not_initialized")
            end
            local normalized = SettingsSchema.normalize(values, inCombat)
            if not normalized.ok then
                return normalized
            end
            staged.account.settings = normalized.value
            return Result.ok("staged")
        end

        function SavedVariablesAdapter:flushToGlobals()
            if staged == nil then
                return Result.err("saved_variables_not_initialized")
            end
            rawset(_G, "KiDB", copy(staged.account))
            rawset(_G, "KiCharDB", copy(staged.character))
            return Result.ok("staged_for_client_persistence")
        end

        function SavedVariablesAdapter:snapshot()
            return staged and copy(staged) or nil
        end

        function SavedVariablesAdapter:reset()
            staged = nil
        end

        return SavedVariablesAdapter
    end
)

assert(registration.ok, registration.code)
