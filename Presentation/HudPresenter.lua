local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Presentation/HudPresenter.lua")

local registration = Ki.registerModule(
    "Presentation.HudPresenter",
    { "Core.Result", "Presentation.ViewModels" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local ViewModels = dependencies["Presentation.ViewModels"]
        local HudPresenter = {}

        local function recommendationView(input)
            local guidance = input.guidance or {}
            if guidance.state == "visible" then
                local spell = input.spell or {}
                return {
                    state = spell.bindingState == "unbound" and "unbound" or "visible",
                    spellKey = spell.key,
                    icon = spell.icon,
                    name = input.showSpellName ~= false and spell.name or nil,
                    keybind = input.showKeybind ~= false and spell.keybind or nil,
                    cooldownBindingID = spell.bindingID,
                    reason = guidance.reason,
                }
            elseif guidance.state == "delay_timer" then
                return { state = "waiting", reason = guidance.reason }
            elseif guidance.state == "disabled" then
                return {
                    state = guidance.reason == "review_only" and "missing" or "unavailable",
                    reason = guidance.reason,
                }
            end
            return { state = "missing", reason = guidance.reason }
        end

        local function resourceView(resource, expectedBindingPrefix)
            resource = resource or { state = "unavailable" }
            if resource.state == "plain" then
                return {
                    state = "plain",
                    value = resource.value,
                    maximum = resource.maximum,
                    slots = resource.slots,
                }
            elseif
                resource.state == "display_only"
                and type(resource.bindingID) == "string"
                and resource.bindingID:match("^" .. expectedBindingPrefix)
            then
                return { state = "display_only", bindingID = resource.bindingID }
            end
            return { state = "unavailable", reason = resource.reason or "unavailable" }
        end

        function HudPresenter.present(input)
            if type(input) ~= "table" or type(input.guidance) ~= "table" then
                return Result.err("invalid_hud_presenter_input")
            end
            local viewModel = {
                schemaVersion = 1,
                visible = input.visible ~= false,
                mode = input.guidance.mode,
                recommendation = recommendationView(input),
                runes = resourceView(input.runes, "runes:"),
                runicPower = resourceView(input.runicPower, "runic_power:"),
                cast = resourceView(input.cast, "cast:"),
                accessibility = {
                    highContrast = input.highContrast == true,
                    motion = input.motion or "normal",
                    fontScale = input.fontScale or 1,
                },
            }
            return ViewModels.validate(viewModel)
        end

        return HudPresenter
    end
)

assert(registration.ok, registration.code)
