local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Simulator/FakeClock.lua")

local registration = Ki.registerModule(
    "Simulator.FakeClock",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local FakeClock = {}

        function FakeClock.new(startAt)
            local current = startAt or 0
            if type(current) ~= "number" or current < 0 then
                return Result.err("invalid_fake_clock_start")
            end
            local timers = {}
            local nextTimerID = 0
            local nextOrder = 0
            local clock = {}

            local function sortTimers()
                table.sort(timers, function(left, right)
                    if left.at == right.at then
                        return left.order < right.order
                    end
                    return left.at < right.at
                end)
            end

            local function runDue()
                sortTimers()
                while timers[1] ~= nil and timers[1].at <= current do
                    local timer = table.remove(timers, 1)
                    if not timer.cancelled then
                        local ok = pcall(timer.callback, current)
                        if not ok then
                            return Result.err("fake_timer_callback_failed", { timerID = timer.id })
                        end
                    end
                end
                return Result.ok(true)
            end

            function clock:now()
                return current
            end

            function clock:advanceTo(timestamp)
                if type(timestamp) ~= "number" or timestamp < current then
                    return Result.err("fake_clock_cannot_reverse")
                end
                current = timestamp
                return runDue()
            end

            function clock:advanceBy(delta)
                if type(delta) ~= "number" or delta < 0 then
                    return Result.err("invalid_fake_clock_delta")
                end
                return self:advanceTo(current + delta)
            end

            function clock:schedule(at, callback)
                if type(at) ~= "number" or at < current or type(callback) ~= "function" then
                    return Result.err("invalid_fake_timer")
                end
                nextTimerID = nextTimerID + 1
                nextOrder = nextOrder + 1
                local timer = {
                    id = nextTimerID,
                    at = at,
                    order = nextOrder,
                    callback = callback,
                    cancelled = false,
                }
                timers[#timers + 1] = timer
                return Result.ok({
                    id = timer.id,
                    cancel = function()
                        timer.cancelled = true
                    end,
                })
            end

            function clock:drain()
                while #timers > 0 do
                    sortTimers()
                    local advanced = self:advanceTo(timers[1].at)
                    if not advanced.ok then
                        return advanced
                    end
                end
                return Result.ok(true)
            end

            function clock:pendingCount()
                local count = 0
                for _, timer in ipairs(timers) do
                    if not timer.cancelled then
                        count = count + 1
                    end
                end
                return count
            end

            function clock:reset(timestamp)
                current = timestamp or startAt or 0
                timers = {}
                nextTimerID = 0
                nextOrder = 0
            end

            return Result.ok(clock)
        end

        return FakeClock
    end
)

assert(registration.ok, registration.code)
