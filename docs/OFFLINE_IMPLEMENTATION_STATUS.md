# ki offline implementation status and client handoff

> Status date: 2026-07-29
>
> Conclusion: the offline mainline is ready for continued development and
> regression testing; real-client Gates and pixel UI remain incomplete.

## Implemented

| Scope | Status | Evidence |
|---|---|---|
| Engineering baseline | Complete | `make verify`, reproducible Retail/PTR packages |
| `wowlua-ls` | Complete | v0.27.1 pinned by version and SHA-256; local and CI checks |
| Core | Implemented offline | Result, SafeValue, EventBus, capabilities, Guidance, sessions, learning, store |
| Simulator | Implemented; Gate open | FakeClock, FakeApi, TraceImporter, 20 synthetic scenarios, deterministic replay |
| Frost domain | Implemented behind Gate | Catalog, timeline, metrics, Insights, goals, curriculum, localization |
| Non-visual presentation | Implemented offline | HUD, Review and Onboarding ViewModels, settings, theme |
| WoW boundary skeleton | Implemented; contract open | Spell, power, rune, binding, locale, clock, SavedVariables, runtime |

The Simulator cannot formally exit its phase until at least one sanitized target
client trace exists. Frost resource Insights remain disabled and synthetic fixtures
cannot pass the Review Data Gate.

## Forced-off capabilities

- `AssistedCombatAdapter.clientGateVerified = false`;
- Frost `reviewDataGate = "unverified"`;
- `/ki simulate` is available only through the offline `make simulate` entry;
- no automatic Rescue, recommendation match rate, response time, DPS loss, or
  custom APL;
- no protected buttons, automated casting, automatic key binding, or action-bar
  modification.

## Sequence on a WoW-capable machine

1. Install the generated Retail or PTR package and confirm the target build and
   Interface number.
2. Run the client feasibility probe and record API presence, four-state returns,
   event order, Secret Values, and taint behavior.
3. Export and sanitize at least one Guidance plus Practice trace.
4. Import Trace v1, replay it 100 times, and compare it with annotated video.
5. Complete the minimum production slice: EventAdapter → Runtime → Presenter →
   ki-owned non-protected Frame.
6. Only then implement and enable the verified Assisted Combat method.
7. Implement the HUD Frames, Settings Panel, Onboarding, Review Panel, and
   DisplayBridge.
8. Run the default UI, ElvUI, and action-bar addon matrix and capture screenshots,
   performance, and taint evidence.
9. Independently review the API, integration, and Review Data Gates.

## First client acceptance checklist

- The AddOn loads and boots without a Lua error.
- Exact Assisted Combat methods, arguments, boolean semantics, and returns are
  recorded.
- The `checkForVisibleButton=true/false` difference is recorded.
- Recommendation, player cast, combat, resource, and rune event order is recorded.
- Plain, secret, missing, and error samples exist.
- Secret Values do not enter Domain state, SavedVariables, logs, or exports.
- Reload, specialization changes, and talent changes safely abort Practice.
- ki Frames are non-protected and do not cast, change bindings, or move third-party
  action bars.
- Full, Delayed, Review Only, and manual Rescue have screenshots and video.
- enUS/zhCN, 1080p, UI scale, Reduced Motion, and High Contrast are checked.

## Current offline verification

```text
wowlua-ls: no issues
Busted: 54 passing
Property tests: 500 seeds × Lua 5.4 and LuaJIT
Scenario baseline: 20 passing
Trace/Simulator focused tests: 7 passing
Coverage: 87.25% (threshold 85%)
Compliance: passing
Retail/PTR zip verification: passing
Reproducible build: passing
```

These results prove offline determinism, packaging, and static API contracts. They
do not prove real Secret Value behavior, taint, FrameXML behavior, event ordering,
visual appearance, or in-client performance.
