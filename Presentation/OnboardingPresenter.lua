local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Presentation/OnboardingPresenter.lua")

local registration = Ki.registerModule(
    "Presentation.OnboardingPresenter",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local OnboardingPresenter = {}

        local mappings = {
            quick_start = {
                guidanceMode = "full",
                showSpellName = true,
                showKeybind = true,
                showTeachingCards = false,
                suggestTrainingGoal = false,
                reviewPresentation = "panel",
            },
            learn_class = {
                guidanceMode = "full",
                showSpellName = true,
                showKeybind = true,
                showTeachingCards = true,
                suggestTrainingGoal = true,
                reviewPresentation = "panel",
            },
            hud_only = {
                guidanceMode = "review_only",
                showSpellName = false,
                showKeybind = false,
                showTeachingCards = false,
                suggestTrainingGoal = false,
                reviewPresentation = "panel",
            },
        }

        function OnboardingPresenter.settingsFor(option)
            local mapping = mappings[option]
            if mapping == nil then
                return Result.err("unknown_onboarding_option")
            end
            local copy = {}
            for key, value in pairs(mapping) do
                copy[key] = value
            end
            return Result.ok(copy)
        end

        function OnboardingPresenter.present(selected)
            return Result.ok({
                schemaVersion = 1,
                selected = selected,
                options = { "quick_start", "learn_class", "hud_only" },
                preview = mappings[selected] or mappings.quick_start,
            })
        end

        return OnboardingPresenter
    end
)

assert(registration.ok, registration.code)
