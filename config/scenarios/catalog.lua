local function plain(value)
    return { kind = "plain", value = value }
end

local function unavailable(kind, reason)
    return { kind = kind, reason = reason }
end

local function scenario(name, config, events, finalState)
    return {
        schemaVersion = 1,
        name = name,
        source = "synthetic",
        tags = { "offline" },
        config = config or {},
        events = events,
        expected = { finalState = finalState },
    }
end

return {
    scenario("full_guidance_basic", { mode = "full" }, {
        { at = 1, type = "RECOMMENDATION_CHANGED", recommendation = plain(49020) },
    }, { guidance = { state = "visible", recommendationSpellID = 49020 } }),

    scenario("delayed_guidance_stable", { mode = "delayed", delay = 0.5 }, {
        { at = 1, type = "RECOMMENDATION_CHANGED", recommendation = plain(49020) },
        { at = 1.5, type = "CLOCK_TICK" },
    }, { guidance = { state = "visible", reason = "delay_elapsed" } }),

    scenario("delayed_guidance_changes", { mode = "delayed", delay = 0.5 }, {
        { at = 1, type = "RECOMMENDATION_CHANGED", recommendation = plain(49020) },
        { at = 1.2, type = "RECOMMENDATION_CHANGED", recommendation = plain(49184) },
        { at = 1.7, type = "CLOCK_TICK" },
    }, { guidance = { state = "visible", recommendationSpellID = 49184 } }),

    scenario("review_only", { mode = "review_only" }, {
        { at = 1, type = "RECOMMENDATION_CHANGED", recommendation = plain(49020) },
    }, { guidance = { state = "disabled", reason = "review_only" } }),

    scenario("manual_rescue", { mode = "delayed", delay = 10 }, {
        { at = 1, type = "RECOMMENDATION_CHANGED", recommendation = plain(49020) },
        { at = 1.1, type = "RESCUE_REQUESTED", source = "user" },
    }, { guidance = { state = "visible", reason = "manual_rescue" } }),

    scenario("recommendation_missing", { mode = "full" }, {
        {
            at = 1,
            type = "RECOMMENDATION_CHANGED",
            recommendation = unavailable("missing", "no_recommendation"),
        },
    }, { guidance = { state = "waiting", reason = "no_recommendation" } }),

    scenario("recommendation_api_error", { mode = "full" }, {
        {
            at = 1,
            type = "RECOMMENDATION_CHANGED",
            recommendation = unavailable("error", "api_error"),
        },
    }, { guidance = { state = "waiting", reason = "api_error" } }),

    scenario("recommendation_flapping", { mode = "delayed", delay = 0.5 }, {
        { at = 1, type = "RECOMMENDATION_CHANGED", recommendation = plain(49020) },
        { at = 1.2, type = "RECOMMENDATION_CHANGED", recommendation = plain(49184) },
        { at = 1.4, type = "RECOMMENDATION_CHANGED", recommendation = plain(49020) },
    }, { guidance = { state = "delay_timer", candidateSpellID = 49020 } }),

    scenario("visible_button_difference", { mode = "full", checkForVisibleButton = true }, {
        { at = 1, type = "RECOMMENDATION_CHANGED", recommendation = plain(49020) },
    }, { guidance = { state = "visible" } }),

    scenario("unbound_recommendation", { mode = "full", binding = "UNBOUND" }, {
        { at = 1, type = "RECOMMENDATION_CHANGED", recommendation = plain(49020) },
    }, { guidance = { state = "visible", recommendationSpellID = 49020 } }),

    scenario("single_segment", { minimumSegmentSeconds = 1 }, {
        { at = 0, type = "PRACTICE_START_REQUESTED", source = "user" },
        { at = 1, type = "COMBAT_STARTED" },
        { at = 5, type = "COMBAT_ENDED" },
        { at = 8, type = "PRACTICE_STOP_REQUESTED", reason = "manual" },
    }, { practice = { state = "reviewed", finalized = { segments = { { duration = 4 } } } } }),

    scenario("multi_segment_practice", { minimumSegmentSeconds = 1 }, {
        { at = 0, type = "PRACTICE_START_REQUESTED", source = "user" },
        { at = 1, type = "COMBAT_STARTED" },
        { at = 5, type = "COMBAT_ENDED" },
        { at = 8, type = "CLOCK_TICK" },
        { at = 10, type = "COMBAT_STARTED" },
        { at = 15, type = "COMBAT_ENDED" },
        { at = 18, type = "PRACTICE_STOP_REQUESTED", reason = "manual" },
    }, { practice = { state = "reviewed", finalized = { segments = { {}, {} } } } }),

    scenario("grace_reentry", { minimumSegmentSeconds = 1 }, {
        { at = 0, type = "PRACTICE_START_REQUESTED", source = "user" },
        { at = 1, type = "COMBAT_STARTED" },
        { at = 5, type = "COMBAT_ENDED" },
        { at = 7, type = "COMBAT_STARTED" },
        { at = 10, type = "COMBAT_ENDED" },
        { at = 12, type = "PRACTICE_STOP_REQUESTED", reason = "manual" },
    }, { practice = { finalized = { segments = { { duration = 9 } } } } }),

    scenario("short_segment_dropped", { minimumSegmentSeconds = 2 }, {
        { at = 0, type = "PRACTICE_START_REQUESTED", source = "user" },
        { at = 1, type = "COMBAT_STARTED" },
        { at = 2, type = "COMBAT_ENDED" },
        { at = 3, type = "PRACTICE_STOP_REQUESTED", reason = "manual" },
    }, { practice = { state = "dropped", finalized = { droppedSegments = { {} } } } }),

    scenario("manual_practice_stop", { minimumSegmentSeconds = 1 }, {
        { at = 0, type = "PRACTICE_START_REQUESTED", source = "user" },
        { at = 1, type = "COMBAT_STARTED" },
        { at = 5, type = "PRACTICE_STOP_REQUESTED", reason = "manual" },
    }, { practice = { state = "reviewed", finalized = { duration = 5 } } }),

    scenario("reload_mid_practice", {}, {
        { at = 0, type = "PRACTICE_START_REQUESTED", source = "user" },
        { at = 2, type = "RELOAD_PENDING" },
    }, { practice = { state = "aborted", finalized = { aborted = true, reason = "reload" } } }),

    scenario("secret_power_mid_session", {}, {
        { at = 1, type = "RESOURCE_OBSERVED", quality = "unavailable", reason = "secret" },
    }, { clock = 1 }),

    scenario("secret_runes", {}, {
        { at = 1, type = "RUNES_OBSERVED", quality = "unavailable", reason = "secret" },
    }, { clock = 1 }),

    scenario("capability_epoch_change", {}, {
        {
            at = 1,
            type = "CAPABILITIES_CHANGED",
            capabilitySet = { assistedCombat = "unavailable" },
        },
    }, { guidance = { state = "disabled", reason = "api_unavailable" } }),

    scenario("ptr_api_missing", { assistedCombatAvailable = false }, {
        {
            at = 1,
            type = "RECOMMENDATION_CHANGED",
            recommendation = unavailable("missing", "api_unavailable"),
        },
    }, { guidance = { state = "disabled", reason = "api_unavailable" } }),
}
