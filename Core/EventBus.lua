local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Core/EventBus.lua")

local registration = Ki.registerModule(
    "Core.EventBus",
    { "Core.Result", "Core.EventTypes" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local EventTypes = dependencies["Core.EventTypes"]
        local EventBus = {}

        function EventBus.new()
            local subscriptions = {}
            local diagnostics = {}
            local queue = {}
            local dispatching = false
            local nextID = 0
            local bus = {}

            function bus:subscribe(eventType, handler)
                if not EventTypes.isKnown(eventType) then
                    return Result.err("unknown_event_type", { eventType = eventType })
                end
                if type(handler) ~= "function" then
                    return Result.err("invalid_event_handler")
                end
                nextID = nextID + 1
                subscriptions[eventType] = subscriptions[eventType] or {}
                subscriptions[eventType][#subscriptions[eventType] + 1] = {
                    id = nextID,
                    handler = handler,
                }
                return Result.ok(nextID)
            end

            function bus:unsubscribe(subscriptionID)
                for _, handlers in pairs(subscriptions) do
                    for index, entry in ipairs(handlers) do
                        if entry.id == subscriptionID then
                            table.remove(handlers, index)
                            return Result.ok(true)
                        end
                    end
                end
                return Result.err("subscription_not_found", { id = subscriptionID })
            end

            local function deliver(event)
                local handlers = subscriptions[event.type] or {}
                local snapshot = {}
                for index, entry in ipairs(handlers) do
                    snapshot[index] = entry
                end
                for _, entry in ipairs(snapshot) do
                    local ok = pcall(entry.handler, event.payload, event.type)
                    if not ok then
                        diagnostics[#diagnostics + 1] = {
                            code = "event_handler_failed",
                            eventType = event.type,
                            subscriptionID = entry.id,
                        }
                    end
                end
            end

            function bus:dispatch(eventType, payload)
                local valid = EventTypes.validate(eventType, payload)
                if not valid.ok then
                    return valid
                end

                queue[#queue + 1] = { type = eventType, payload = payload }
                if dispatching then
                    return Result.ok("queued")
                end

                dispatching = true
                while #queue > 0 do
                    local event = table.remove(queue, 1)
                    deliver(event)
                end
                dispatching = false
                return Result.ok("delivered")
            end

            function bus:getDiagnostics()
                local copy = {}
                for index, diagnostic in ipairs(diagnostics) do
                    copy[index] = {
                        code = diagnostic.code,
                        eventType = diagnostic.eventType,
                        subscriptionID = diagnostic.subscriptionID,
                    }
                end
                return copy
            end

            function bus:reset()
                subscriptions = {}
                diagnostics = {}
                queue = {}
                dispatching = false
                nextID = 0
            end

            return bus
        end

        return EventBus
    end
)

assert(registration.ok, registration.code)
