# Decisions

## Owner map

The role allocation below is authoritative for task ownership. Concrete people or
persistent Agent tasks must replace `unbound` before that role performs a blocking
Gate or signs evidence.

| Owner ID | Responsibility | Concrete assignee | Status |
|---|---|---|---|
| `PO` | Product scope and Go/No-Go | repository owner | active |
| `ARCH` | Architecture and production integration | primary implementation agent | active |
| `BUILD` | Build, manifest, CI, packaging | primary implementation agent | active |
| `CLIENT` | WoW client evidence and production adapters | repository owner on WoW-capable machine | scheduled for client Gate |
| `CORE` | Core and state machines | primary implementation agent | active after Gate |
| `SIM` | Simulator and automated verification | primary implementation agent | active |
| `FROST` | Frost domain and content | primary implementation agent | implementation active; independent content signoff pending |
| `UI` | Presenter, HUD, settings and UX | primary implementation agent | active after Gate |
| `AUDIT` | Independent evidence/compliance review | unbound independent reviewer | blocked for Gate signatures |

The primary implementation agent may implement multiple lanes but cannot sign as
`AUDIT` for its own output.

## Engineering decisions

### D-0001 — Lua runtimes

- Status: accepted for Phase 0
- Decision: use LuaJIT 2.1.1772619647 for Lua 5.1 compatibility smoke and pinned
  Lua 5.4.8 for tooling.
- Reason: Homebrew does not provide a separate `lua@5.1` formula; WoW compatibility
  still needs a 5.1-compatible runtime.
- Revisit: when the target client build confirms its exact Lua behavior.

### D-0002 — Module loading

- Status: accepted
- Decision: explicit module factories registered through `Bootstrap.lua`;
  `config/module_manifest.lua` is the only production load-order source.

### D-0003 — Localization

- Status: accepted
- Decision: repository-local key registry with `enUS` fallback and exact
  `enUS`/`zhCN` key/placeholder validation.

### D-0004 — License

- Status: accepted for development, PO must reconfirm before first public release
- Decision: MIT License, copyright held by ki contributors.

### D-0005 — Build channels

- Status: draft pending Phase -1
- Decision: build separate retail/PTR packages; never claim both channels from one
  archive. Current Interface numbers are assumptions, not client evidence.

### D-0006 — Development tools

- Status: accepted for Phase 0
- Decision: Busted 2.3.0, Luacheck 1.2.0, LuaCov 0.17.0, and StyLua 2.5.2.
- Constraint: prefer the user LuaRocks 5.4 tree; Lua 5.5 Luacheck wrappers are not
  used because Luacheck 1.2.0 is incompatible with Lua 5.5 syntax rules.

### D-0007 — Wowless lock

- Status: conditional
- Decision: lock `wowless/wowless` to
  `95e7b3178a9263b396ef4813ac4bae8e08a25ade`.
- Blocker: Docker is unavailable on the current machine, so no smoke result is
  claimed.

### D-0008 — WoW-aware static analysis

- Status: accepted
- Decision: pin `wowlua-ls` v0.27.1 and require `wowlua_ls check .` in local and CI
  verification.
- Integrity: platform assets are locked by SHA-256 in `tools/wowlua-ls.lock`.
- Boundary: static API/type success is not client runtime evidence.

### D-0009 — Offline-first implementation

- Status: accepted by repository owner
- Decision: implement Core, Simulator, Frost Domain, presentation contracts,
  settings, persistence, and safe Adapter boundaries before the real-client Gate.
- Constraint: synthetic scenarios may verify deterministic behavior but cannot hard
  freeze WoW API/event semantics or satisfy a client Gate.

### D-0010 — Gate-protected client-dependent behavior

- Status: accepted
- Decision: `AssistedCombatAdapter.clientGateVerified` remains false and Frost
  `reviewDataGate` remains `unverified` in offline builds.
- Exit: change only with target-build evidence, updated contract fixtures, and the
  required independent Gate review.
