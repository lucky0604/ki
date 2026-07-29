local Ki =
    assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Domain/Guidance/GuidanceHistory.lua")

local registration = Ki.registerModule(
    "Domain.Guidance.GuidanceHistory",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local GuidanceHistory = {}

        local function copy(entry)
            return {
                at = entry.at,
                state = entry.state,
                spellID = entry.spellID,
                reason = entry.reason,
            }
        end

        function GuidanceHistory.new(limit)
            local capacity = limit or 256
            if type(capacity) ~= "number" or capacity < 1 or capacity % 1 ~= 0 then
                return Result.err("invalid_guidance_history_limit")
            end
            local entries = {}
            local history = {}

            function history:append(entry)
                if
                    type(entry) ~= "table"
                    or type(entry.at) ~= "number"
                    or entry.at < 0
                    or type(entry.state) ~= "string"
                then
                    return Result.err("invalid_guidance_history_entry")
                end
                if entry.spellID ~= nil and type(entry.spellID) ~= "number" then
                    return Result.err("invalid_guidance_history_spell")
                end
                local latest = entries[#entries]
                if
                    latest
                    and latest.state == entry.state
                    and latest.spellID == entry.spellID
                    and latest.reason == entry.reason
                then
                    return Result.ok(false)
                end
                entries[#entries + 1] = copy(entry)
                if #entries > capacity then
                    table.remove(entries, 1)
                end
                return Result.ok(true)
            end

            function history:latest()
                local entry = entries[#entries]
                return entry and copy(entry) or nil
            end

            function history:since(timestamp)
                if type(timestamp) ~= "number" then
                    return Result.err("invalid_guidance_history_time")
                end
                local selected = {}
                for _, entry in ipairs(entries) do
                    if entry.at >= timestamp then
                        selected[#selected + 1] = copy(entry)
                    end
                end
                return Result.ok(selected)
            end

            function history:snapshot()
                local snapshot = {}
                for index, entry in ipairs(entries) do
                    snapshot[index] = copy(entry)
                end
                return snapshot
            end

            function history:reset()
                entries = {}
            end

            return Result.ok(history)
        end

        return GuidanceHistory
    end
)

assert(registration.ok, registration.code)
