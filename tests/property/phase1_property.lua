local loadAddon = dofile("tests/helpers/load_addon.lua")
local Ki = loadAddon()
local SafeValue = Ki.getModule("Core.SafeValue")
local GuidanceService = Ki.getModule("Domain.Guidance.GuidanceService")
local PracticeSessionManager = Ki.getModule("Domain.Sessions.PracticeSessionManager")

local function generator(seed)
    local state = seed
    return function(maximum)
        state = (state * 1103515245 + 12345) % 2147483648
        return state % maximum
    end
end

for seed = 1, 500 do
    local random = generator(seed)
    local guidance = assert(GuidanceService.new({
        mode = random(2) == 0 and "full" or "delayed",
        delaySeconds = 0.3,
    }).value)
    local at = 0
    for _ = 1, 30 do
        at = at + 0.1
        local choice = random(4)
        if choice == 0 then
            assert(guidance:observe(SafeValue.secret("restricted"), at).ok)
            assert(guidance:snapshot().candidateSpellID == nil)
        elseif choice == 1 then
            assert(guidance:observe(SafeValue.missing("none"), at).ok)
            assert(guidance:snapshot().candidateSpellID == nil)
        else
            assert(guidance:observe(SafeValue.plain(49020 + random(3)), at).ok)
        end
        at = at + 0.1
        assert(guidance:tick(at).ok)
    end
    assert(guidance:snapshot().candidateSince == nil or guidance:snapshot().candidateSince >= 0)

    local sessions = assert(PracticeSessionManager.new({
        graceSeconds = 3,
        minimumSegmentSeconds = 1,
        practiceIDStart = seed * 10,
        segmentIDStart = seed * 100,
    }).value)
    assert(sessions:start(0, "property").ok)
    at = 1
    local combatCount = 1 + random(8)
    for _ = 1, combatCount do
        assert(sessions:onCombatStarted(at).ok)
        at = at + 0.5 + random(30) / 10
        assert(sessions:onCombatEnded(at).ok)
        at = at + random(50) / 10
        assert(sessions:tick(at).ok)
    end
    local finalized = assert(sessions:stop(at + 1, "property").value)
    local ids = {}
    for _, group in ipairs({ finalized.segments, finalized.droppedSegments }) do
        for _, segment in ipairs(group) do
            assert(segment.duration >= 0)
            assert(ids[segment.id] == nil)
            ids[segment.id] = true
        end
    end
    assert(sessions:stop(at + 2, "property").value == finalized)
end

io.write("500 property seeds passed\n")
