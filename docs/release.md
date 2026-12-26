# Release Process
For the [OreCrafter Mod Portal entry](https://mods.factorio.com/mod/orecrafter/downloads), compare the latest published version with `info.json` before packaging. The new version must match the first entry in `changelog.txt` and the ZIP filename. Upload the ZIP directly.

## Linux
Use `./release.sh` to create a Factorio-compatible ZIP in `dist/`.

## Output
- `dist/<mod-name>_<version>/` staging folder
- `dist/<mod-name>_<version>.zip` upload-ready archive

## Notes
- The release script excludes dev-only files and folders (e.g., `docs`, `scripts`, `AGENTS.md`, `release.sh`).
- The script requires `zip` and either `node` or `jq` to read `info.json`.

## Windows
`./scripts/test.ps1` builds and tests a new ZIP in a separate run directory. Copy the exact archive printed after a successful run to `dist/` for distribution. Keep the helper mod and test saves out of the release.

With the sibling No Aquilo project present, run all five cases from PowerShell 7.

```powershell
./scripts/test.ps1 -Cases base,space,base-options,options,no-aquilo
```

The [2.1.0 verification record](testing.md#verified-build) includes the SHA-256 digest for `dist/orecrafter_2.1.0.zip`.
