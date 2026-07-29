# Phase 0a engineering baseline evidence

- Date: 2026-07-29
- Owner: `BUILD`
- Evidence reviewer: pending `AUDIT` binding
- Git repository: initialized, branch `main`, no commits yet

## Toolchain

| Tool | Version/result |
|---|---|
| Lua tooling runtime | 5.4.8 |
| Lua 5.1 compatibility runtime | LuaJIT 2.1.1772619647 |
| Busted | 2.3.0 |
| Luacheck | 1.2.0 |
| LuaCov | 0.17.0 |
| StyLua | 2.5.2 |

LuaRocks tools are installed in the user 5.4 tree. The Makefile prefers that tree
over the incompatible Lua 5.5 wrappers.

## Verification

`make verify`:

- StyLua check passed;
- Luacheck: 0 warnings / 0 errors across 18 Lua files;
- Lua 5.4 smoke: 5/5 passed;
- LuaJIT smoke: 5/5 passed;
- Busted: 12 successes / 0 failures / 0 errors;
- compliance production scan passed;
- deliberate compliance violation was rejected;
- retail/PTR/I0 manifests passed with five production modules;
- retail/PTR zip audit passed;
- consecutive retail archives were byte-identical.

`make coverage`:

- Included Phase 0 production/tooling modules: 90.70% line coverage;
- Phase 1's state-transition/invariant and branch thresholds are not claimed yet.

## Artifacts

| Artifact | SHA-256 |
|---|---|
| `dist/ki-0.1.0-dev-retail-120007.zip` | `cc5fdfae3a9f4c098f5319cb65c08b272c578898fa95a946120241b6f8866433` |
| `dist/ki-0.1.0-dev-ptr-120100.zip` | `b7d63e67f4259db32e5d6d605257cd9fe3a588aa27180ff120951f6981ddf8f1` |

Interface values remain planning assumptions. These artifacts are engineering
smoke packages, not client-validated releases.

## Open blockers

| Blocker | Owner | Target | Exit condition |
|---|---|---|---|
| Wowless smoke cannot run because Docker is unavailable | `BUILD` | Before Phase 0b Exit; target 2026-08-01 | Install Docker and execute locked commit |
| No target-build KiProbe evidence | `CLIENT` | Before Phase 0b Entry; target 2026-08-01 | Run Phase -1 matrix on live/PTR |
| No independent Gate signer | `AUDIT` | Before `PM1-GATE-01`; target 2026-08-01 | Bind an independent reviewer in `DECISIONS.md` |
| No Frost content signer | `FROST` | Before Phase 3 Entry; target 2026-08-15 | Bind a Frost reviewer |
