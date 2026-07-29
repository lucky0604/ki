local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Domain/Learning/Progression.lua")

local registration = Ki.registerModule(
    "Domain.Learning.Progression",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local Progression = {}

        local orderedModes = {
            "full_guidance",
            "compact_guidance",
            "delayed_guidance",
            "rescue_guidance",
            "review_only",
        }
        local enabled = {
            full_guidance = true,
            delayed_guidance = true,
            review_only = true,
        }

        function Progression.new(initialMode)
            local current = initialMode or "full_guidance"
            if not enabled[current] then
                return Result.err("progression_mode_unavailable", { mode = current })
            end
            local progression = {}

            function progression:current()
                return current
            end

            function progression:setFromUser(mode)
                if not enabled[mode] then
                    return Result.err("progression_mode_unavailable", { mode = mode })
                end
                current = mode
                return Result.ok(current)
            end

            function progression:suggestNext()
                local currentIndex = 1
                for index, mode in ipairs(orderedModes) do
                    if mode == current then
                        currentIndex = index
                        break
                    end
                end
                for index = currentIndex + 1, #orderedModes do
                    if enabled[orderedModes[index]] then
                        return Result.ok(orderedModes[index])
                    end
                end
                return Result.ok(nil)
            end

            function progression:migrate(saved)
                if type(saved) ~= "table" then
                    return Result.err("invalid_progression_data")
                end
                local mode = saved.mode
                if not enabled[mode] then
                    mode = "full_guidance"
                end
                current = mode
                return Result.ok(current)
            end

            function progression:snapshot()
                return { schemaVersion = 1, mode = current }
            end

            return Result.ok(progression)
        end

        return Progression
    end
)

assert(registration.ok, registration.code)
