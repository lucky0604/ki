local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before UI/Settings/SettingsSchema.lua")

local registration = Ki.registerModule(
    "UI.Settings.SettingsSchema",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local SettingsSchema = { version = 1 }

        local defaults = {
            guidanceMode = "full",
            guidanceDelay = 0.5,
            showSpellName = true,
            showKeybind = true,
            showTeachingCards = false,
            suggestTrainingGoal = false,
            hudLocked = true,
            hudScale = 1,
            iconSize = 48,
            barWidth = 154,
            barHeight = 8,
            fontScale = 1,
            theme = "frost",
            highContrast = false,
            motion = "normal",
            reviewPresentation = "panel",
            historyLimit = 50,
            locale = "auto",
            debugEnabled = false,
        }

        local enums = {
            guidanceMode = { full = true, delayed = true, review_only = true },
            guidanceDelay = { [0.5] = true, [1.0] = true, [1.5] = true },
            iconSize = { [40] = true, [48] = true, [56] = true },
            barHeight = { [6] = true, [8] = true, [10] = true, [12] = true },
            theme = { frost = true, high_contrast = true },
            motion = { normal = true, reduced = true, off = true },
            reviewPresentation = { panel = true, notification = true, off = true },
            historyLimit = { [10] = true, [25] = true, [50] = true },
            locale = { auto = true, enUS = true, zhCN = true },
        }

        local ranges = {
            hudScale = { 0.75, 1.5 },
            barWidth = { 120, 220 },
            fontScale = { 0.8, 1.4 },
        }

        local function copyDefaults()
            local copy = {}
            for key, value in pairs(defaults) do
                copy[key] = value
            end
            return copy
        end

        function SettingsSchema.normalize(input, inCombat)
            input = type(input) == "table" and input or {}
            local normalized = copyDefaults()
            local corrections = {}
            for key, default in pairs(defaults) do
                local value = input[key]
                if value ~= nil and type(value) == type(default) then
                    if enums[key] ~= nil and not enums[key][value] then
                        corrections[key] = "invalid_enum"
                    elseif
                        ranges[key] ~= nil
                        and (value < ranges[key][1] or value > ranges[key][2])
                    then
                        corrections[key] = "out_of_range"
                    else
                        normalized[key] = value
                    end
                elseif value ~= nil then
                    corrections[key] = "invalid_type"
                end
            end
            if inCombat and input.hudLocked == false then
                normalized.hudLocked = true
                corrections.hudLocked = "combat_locked"
            end
            return Result.ok({
                schemaVersion = SettingsSchema.version,
                values = normalized,
                corrections = corrections,
            })
        end

        function SettingsSchema.defaults()
            return copyDefaults()
        end

        function SettingsSchema.migrate(saved)
            if type(saved) ~= "table" then
                return SettingsSchema.normalize({})
            end
            if saved.schemaVersion == 1 and type(saved.values) == "table" then
                return SettingsSchema.normalize(saved.values)
            end
            return SettingsSchema.normalize(saved)
        end

        return SettingsSchema
    end
)

assert(registration.ok, registration.code)
