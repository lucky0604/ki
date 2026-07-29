# Offline mainline verification — 2026-07-29

## Scope

Offline Core, Simulator, Frost Domain, presentation contracts, settings,
SavedVariables, safe WoW Adapter boundaries, and runtime composition.

## Command

```sh
make verify
```

## Result

- `wowlua-ls` v0.27.1: no issues in 60 addon files;
- Busted: 54 successes;
- Lua 5.4 and LuaJIT property tests: 500 seeds each;
- Scenario catalog: 20 scenarios passed;
- focused Trace/Simulator suite: 7 successes;
- LuaCov: 87.25%, threshold 85%;
- compliance and negative fixture: passed;
- Retail/PTR TOC and archives: passed;
- reproducible Retail archive comparison: identical.

## Explicit exclusions

No real WoW client was available. This evidence does not pass `GATE-API`,
`GATE-INTEGRATION-0`, `GATE-REVIEW-DATA`, visual UI, Secret/taint, or client
performance acceptance.
