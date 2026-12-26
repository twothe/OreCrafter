# AGENTS
- Project: OreCrafter Factorio mod (Factorio 2.1) that generates ore duplication recipes from detected resources/trees.
- Data stage: `data.lua` declares item-group/subgroups; `data-final-fixes.lua` scans resources/trees and builds recipes.
- Control stage: `control.lua` adjusts starter inventory and adds assemblers + fusion generator.
- Settings: `settings.lua` defines startup tuning for item/fluid duplication and fusion generator power.
- Libraries: use the prototype helpers in `lib/lib_data.lua`. Recipe and planet scanning lives in `data-final-fixes.lua`.
- Conventions: use tabs for indentation; keep `docs/` and `testcases.md` current; maintain `todo.md` during multi-step work.
- Verification: use `pwsh -File scripts/test.ps1` for packaged engine tests. See `docs/testing.md` for the optional No Aquilo case and coverage limits.
