# Compliance

This document is a release-blocking engineering policy.

## Capability classes

### Green

- Render ki-owned non-protected Frames.
- Display Blizzard-provided current recommendation after SafeValue checks.
- Store local settings, bounded session summaries, and anonymized diagnostics.
- Provide static Frost learning content.
- Replay sanitized deterministic fixtures offline.

### Yellow

- Resource/rune metrics in restricted content.
- Duration/opaque display bridges.
- Loadout fingerprinting.
- Any recommendation-derived Review metric.

Yellow features are disabled by default and require target-build evidence,
Feature Flag isolation, an expiry/owner, and explicit Gate approval.

### Red

- Automated casting, targeting, movement, interrupts, or protected-button changes.
- Custom real-time APL/rotation calculation.
- Aura/Combat Log/target-state inference for v0.1 coaching.
- Reading, comparing, formatting, logging, or storing Secret Value content.
- External telemetry, advertising, donation prompts, paid class packs, or obfuscation.

## API boundaries

WoW API calls are allowed only in:

- `Adapters/WoW/`;
- a specifically reviewed `WoWDisplayBridge` implementation.

`Core/`, `Domain/`, `Classes/`, `Presentation/`, and ordinary `UI/` code must not
call WoW APIs. Adapter code converts every value to a stable Result/SafeValue before
it crosses the boundary.

## Secret and opaque values

- Check secrecy before comparison, formatting, arithmetic, table-key use, or logs.
- Only `plain` values may carry business data.
- `secret`, `missing`, and `error` carry stable reasons but no original content.
- Opaque display inputs may move directly from an approved bridge to a native setter;
  they may not enter Domain, ViewModel, snapshots, SavedVariables, or diagnostics.

## Automation

ki does not create spell-casting SecureActionButtons, call protected actions, alter
key bindings/action bars, synthesize input, or make combat decisions for the player.

## Distribution

ki is free and source-visible. The addon contains no advertising, donation UI,
remote Feature Flag service, or paid functionality. Source is not obfuscated.

## Assets

Every redistributed asset must appear in `assets/licenses.yml`. Game-provided icons
are referenced through client APIs/paths and are not copied into the repository.

## Yellow experiment approval

Each experiment records ID, `PO` owner, build/channel, policy/API evidence, coverage
threshold, false-positive budget, expiry, rollback, and `AUDIT` review. Expired or
unreviewed experiments remain disabled.
