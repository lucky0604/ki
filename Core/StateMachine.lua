local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Core/StateMachine.lua")

local registration = Ki.registerModule(
    "Core.StateMachine",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local StateMachine = {}

        local function callHook(hook, ...)
            if hook == nil then
                return Result.ok(true)
            end
            local ok, reason = pcall(hook, ...)
            if not ok then
                return Result.err("state_hook_failed", { reason = tostring(reason) })
            end
            return Result.ok(true)
        end

        function StateMachine.new(definition)
            if
                type(definition) ~= "table"
                or type(definition.initial) ~= "string"
                or type(definition.transitions) ~= "table"
            then
                return Result.err("invalid_state_machine_definition")
            end

            local initial = definition.initial
            local state = initial
            local context = definition.context or {}
            local trace = {}
            local traceLimit = definition.traceLimit or 128
            local machine = {}

            function machine:getState()
                return state
            end

            function machine:getContext()
                return context
            end

            function machine:send(event, payload)
                if type(event) ~= "string" or event == "" then
                    return Result.err("invalid_state_event")
                end
                local byEvent = definition.transitions[state]
                local transition = byEvent and byEvent[event]
                if type(transition) ~= "table" or type(transition.target) ~= "string" then
                    return Result.err("illegal_state_transition", { state = state, event = event })
                end

                if transition.guard ~= nil then
                    local guardOk, allowed = pcall(transition.guard, context, payload, state)
                    if not guardOk then
                        return Result.err("state_guard_failed")
                    end
                    if not allowed then
                        return Result.err("state_guard_rejected", { state = state, event = event })
                    end
                end

                local previous = state
                local exited =
                    callHook(transition.onExit, context, payload, previous, transition.target)
                if not exited.ok then
                    return exited
                end
                local effected =
                    callHook(transition.effect, context, payload, previous, transition.target)
                if not effected.ok then
                    return effected
                end
                local entered =
                    callHook(transition.onEnter, context, payload, previous, transition.target)
                if not entered.ok then
                    return entered
                end

                state = transition.target
                trace[#trace + 1] = { from = previous, event = event, to = state }
                if #trace > traceLimit then
                    table.remove(trace, 1)
                end
                return Result.ok({ from = previous, event = event, to = state })
            end

            function machine:snapshot()
                local copiedTrace = {}
                for index, entry in ipairs(trace) do
                    copiedTrace[index] = { from = entry.from, event = entry.event, to = entry.to }
                end
                return { state = state, trace = copiedTrace }
            end

            function machine:reset()
                state = initial
                trace = {}
            end

            return Result.ok(machine)
        end

        return StateMachine
    end
)

assert(registration.ok, registration.code)
