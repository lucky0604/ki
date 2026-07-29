# Assumptions

Each assumption is draft until the named evidence or Gate accepts it.

| ID | Assumption | Status | Required evidence | Failure action |
|---|---|---|---|---|
| `A-API-001` | Third-party addons can safely read the current Assisted Combat recommendation | draft | Phase -1 live/PTR KiProbe | Remove Guidance |
| `A-EVENT-001` | Player cast and combat events can be normalized into a deterministic internal order | draft | Phase -1 trace + Phase 2 importer | Revise Event contract |
| `A-RESOURCE-001` | At least one Frost resource metric is safely analyzable | draft | Restricted-context client evidence | Keep display-only/static Review |
| `A-INTERFACE-001` | Retail `120007` and PTR `120100` are suitable packaging defaults | draft | Target-client build verification | Change channel config before release |
| `A-WOWLESS-001` | Locked Wowless can provide non-blocking load/Frame smoke | draft | Reproducible local Docker run | Keep it non-blocking |
