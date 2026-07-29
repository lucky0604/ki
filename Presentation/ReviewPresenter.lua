local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Presentation/ReviewPresenter.lua")

local registration = Ki.registerModule(
    "Presentation.ReviewPresenter",
    { "Core.Result", "Presentation.ViewModels", "Locales.Registry" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local ViewModels = dependencies["Presentation.ViewModels"]
        local Locales = dependencies["Locales.Registry"]
        local ReviewPresenter = {}

        local function translate(locale, key, parameters)
            if key == nil then
                return nil
            end
            local translated = Locales.translate(locale, key, parameters)
            return translated.ok and translated.value or nil
        end

        function ReviewPresenter.present(input)
            if type(input) ~= "table" or type(input.summary) ~= "table" then
                return Result.err("invalid_review_presenter_input")
            end
            local locale = input.locale or "enUS"
            local summary = input.summary
            local insight = input.insight
            local goal = input.goal
            local primary = nil
            if insight ~= nil then
                primary = {
                    id = insight.id,
                    kind = insight.kind,
                    confidence = insight.confidence,
                    fact = translate(locale, insight.messageKey, {
                        seconds = string.format("%.1f", insight.evidence.value or 0),
                    }),
                    possibleMeaning = translate(locale, "UI_REVIEW_POSSIBLE_MEANING"),
                    limitations = {},
                }
                for _, key in ipairs(insight.limitationKeys or {}) do
                    primary.limitations[#primary.limitations + 1] = translate(locale, key)
                end
            end
            local coverage = summary.dataQuality and summary.dataQuality.coverageRatio or 0
            local viewModel = {
                schemaVersion = 1,
                title = translate(locale, "UI_REVIEW_TITLE"),
                duration = string.format("%.1fs", summary.duration or 0),
                segments = summary.segmentCount or 0,
                dataQuality = {
                    state = summary.dataQuality and summary.dataQuality.state or "unavailable",
                    coverage = string.format("%.0f%%", coverage * 100),
                },
                primaryInsight = primary,
                limitations = primary and primary.limitations or {},
                actions = {
                    close = true,
                    nextPractice = goal ~= nil
                            and {
                                id = goal.id,
                                label = translate(locale, goal.messageKey, goal.parameterValues),
                            }
                        or nil,
                    viewSkills = true,
                },
            }
            return ViewModels.validate(viewModel)
        end

        return ReviewPresenter
    end
)

assert(registration.ok, registration.code)
