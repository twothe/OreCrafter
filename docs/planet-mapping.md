# Planet Mapping Notes
This document summarizes how OreCrafter infers which outputs belong to which planets and what to watch out for when reading map-gen data.

## Data sources used by OreCrafter
- Planet prototypes expose `map_gen_settings` with `autoplace_controls` and `autoplace_settings`. These are the primary inputs for per-planet output mapping.
- `autoplace_controls` is a dictionary keyed by `AutoplaceControl` names (for example, the control name `"trees"` exists alongside resource controls).
- `autoplace_settings` contains per-entity overrides and a `treat_missing_as_default` flag that can enable entities even when not explicitly listed. When the flag is missing, OreCrafter treats it as `true` (matching the default map-gen behavior).

## Practical implications
- A control name may represent a whole category, not a single entity (e.g., the control `"trees"` does not identify a specific tree prototype). Relying on controls alone can over-include outputs on planets that share a control but not a specific entity.
- `autoplace_settings.entity.settings` is more precise because it keys by entity name, but it can be incomplete when defaults apply or when a planet relies on `treat_missing_as_default`.
- Because map-gen defaults can implicitly enable entities, missing explicit entries does not always mean an entity never appears. Planet output mapping should prefer explicit entity listings, then fall back cautiously to controls.

## OreCrafter rules (current)
- Exclude hidden planets from generation and leave their map settings alone. No Aquilo retains a hidden planet with disabled resource controls.
- Resources: map explicit resource entity entries before removing sources. Remove their generation controls too, since an active control can reintroduce a removed entity via implicit defaults (notably Fulgora scrap).
- Trees: prefer per-entity planet listings (`autoplace_settings.entity.settings`); for trees that only use the generic `"trees"` control, include them only on planets that both expose the `"trees"` control and treat missing entity settings as default, preventing cross-planet leakage while keeping Nauvis default trees (like wood). A shared tree product gets a recipe on each mapped planet.
- If `Restrict planet resources` is enabled and a required mapping is missing, OreCrafter raises a clear error to force explicit mapping or a settings change.

## When to adjust mapping
- If a planet uses implicit defaults (missing explicit entries), you may need to add explicit entries or relax restrictions for accurate planet output lists.
- If a control is too broad (like `"trees"`), tighten mapping to per-entity settings to avoid assigning outputs to unrelated planets.

## References
- Factorio API: `MapGenSettings` and `AutoplaceSettings` describe map-gen controls, entity settings, and defaulting rules.
- Factorio API: `AutoplaceControl` describes control keys such as `"trees"` and resource controls.
- Factorio API: `PlanetPrototype` documents per-planet `map_gen_settings`.

```
https://lua-api.factorio.com/latest/Concepts.html#MapGenSettings
https://lua-api.factorio.com/latest/Concepts.html#AutoplaceSettings
https://lua-api.factorio.com/latest/Concepts.html#AutoplaceControl
https://lua-api.factorio.com/latest/prototypes/PlanetPrototype.html
```
