# ki

ki is a source-visible World of Warcraft Midnight addon in development. It combines
Blizzard's Assisted Combat recommendation with a focused Frost Death Knight HUD,
progressive guidance, local learning content, and factual post-practice review.

The repository now contains the offline application mainline: deterministic Core
state machines, the simulator and trace importer, the Frost domain, presentation
ViewModels, settings, localization, safe WoW Adapter boundaries, SavedVariables, and
an automatically booted production runtime. It does not claim that target WoW APIs,
Secret Value behavior, visual UI, PTR support, or product Gates have passed.

## Product boundaries

- Recommendations come only from Blizzard's Assisted Combat API.
- ki never casts spells, moves protected buttons, or implements a custom APL.
- Domain code does not call WoW APIs.
- Secret or opaque values never enter Domain state, logs, snapshots, or storage.
- Experimental capabilities are disabled by default.
- The addon is free, source-visible, and contains no advertising or donation UI.

Local agent planning workspaces are intentionally excluded from the repository.
The maintained implementation status and client handoff live in
`docs/OFFLINE_IMPLEMENTATION_STATUS.md`.

## Local development

Prerequisites:

- macOS or Linux;
- `make`, `zip`, `unzip`, and `shasum`;
- Lua 5.4, pinned via `lua@5.4`, for tooling;
- LuaJIT for Lua 5.1 compatibility smoke;
- LuaRocks, Busted, Luacheck, LuaCov, and StyLua for the full verification suite;
- `wowlua-ls` v0.27.1, installed with a pinned checksum by `make bootstrap`.

Commands:

```sh
make bootstrap
make unit-smoke
make test
make wowlua-check
make property-tests
make snapshots
make simulate SCENARIO=full_guidance_basic
make lint
make format-check
make compliance
make toc-validate
make package-retail
make package-ptr
make reproducible-build
make verify
```

`make bootstrap` reports missing general tools before installing them. The dedicated
`scripts/install_wowlua_ls.sh` downloads only the pinned platform binary, verifies
its SHA-256, and installs it under the ignored `tools/bin/` directory.

## Dependency direction

```text
Core -> Domain -> Presentation -> UI contracts
WoW API -> Adapters/WoW -> Runtime composition
Fake API -> Simulator -> isolated Runtime world
```

`config/module_manifest.lua` is the only production file/load-order source.
Generated TOC files must not be edited by hand.

## Adding a WoW API

1. Add target-build evidence to the Phase -1 API matrix.
2. Record the decision in `DECISIONS.md`.
3. Call the API only from an approved `Adapters/WoW/` or display bridge boundary.
4. Add plain/secret/missing/error contract tests.
5. Run `make compliance` and the affected client matrix.

## Adding a Scenario

Add a versioned scenario to `config/scenarios/catalog.lua`, keep its name unique,
link it to a requirement/Gate, then run `make trace-tests` and `make snapshots`.
Simulation worlds use isolated clocks and stores and never modify production state.

## Real-client handoff

The exact remaining client and UI work is tracked in
`docs/OFFLINE_IMPLEMENTATION_STATUS.md`.
Do not enable Assisted Combat or Frost Review gates until the evidence listed there
has been collected on the target build.

## Updating fixtures

Fixtures require an upstream URL, target build/commit, SHA-256, retrieval date, and
license/use note. Fixture changes never update production behavior automatically.

## Reporting Secret/taint problems

Stop the affected scenario, record the client build and package hash, remove any
identity/chat/Secret content, disable the affected capability, and open a P0 entry
in `DECISIONS.md`. Do not use `pcall` to hide a policy or taint failure.

## Packaging

Retail and PTR are separate builds:

```sh
make package-retail VERSION=0.1.0-dev
make package-ptr VERSION=0.1.0-dev
```

The current Interface defaults are planning assumptions and remain draft until
Phase -1 confirms the target builds.
