local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Frost/Timeline.lua")

local registration = Ki.registerModule(
    "Classes.DeathKnight.Frost.Timeline",
    { "Core.Result", "Classes.DeathKnight.Frost.SpellCatalog" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local SpellCatalog = dependencies["Classes.DeathKnight.Frost.SpellCatalog"]
        local Timeline = {}

        function Timeline.new(limit)
            local capacity = limit or 256
            if type(capacity) ~= "number" or capacity < 1 then
                return Result.err("invalid_timeline_limit")
            end
            local events = {}
            local unknown = {}
            local timeline = {}

            function timeline:record(at, spellID, segmentID, overrideMap)
                if type(at) ~= "number" or at < 0 or type(segmentID) ~= "string" then
                    return Result.err("invalid_timeline_event")
                end
                local normalized = SpellCatalog.normalize(spellID, overrideMap)
                if not normalized.ok then
                    return normalized
                end
                if normalized.value.status == "unknown" then
                    unknown[spellID] = math.min((unknown[spellID] or 0) + 1, 999)
                    return Result.ok(false)
                end
                events[#events + 1] = {
                    at = at,
                    spellKey = normalized.value.key,
                    segmentID = segmentID,
                    source = "player_cast",
                    normalization = normalized.value.status,
                }
                if #events > capacity then
                    table.remove(events, 1)
                end
                return Result.ok(true)
            end

            function timeline:snapshot()
                return { events = events, unknownCounts = unknown }
            end

            return Result.ok(timeline)
        end

        return Timeline
    end
)

assert(registration.ok, registration.code)
