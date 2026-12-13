# Test queue

Base tag: v0.7.0 (commit ad61e45). The installed official build on the PC reports build ID ad61e45734ef-20261212201213.
Baseline build: Actions run 49098171945 of v0.7.0, success, 21 minutes (checks 7, build 13). Artifact vodka-win64-49098171945, 18 MB, expires 18 Dec 2026. Zip hash f3302928977ed04ec106feaa29fceabbe09d54031837477ea0941e6df0a8eeeb.
Build folder on the PC: builds\base-v0.7.0, set up by prepare-build.ps1 on 13 Dec 2026. The script ran without an error. The launcher config of the build differs from the official one only in larpExe, dataDir and cacheDir.
Not in the official install and not copied: SDL3.dll, xess, mfg, RTX40MFG-UI.ini. The launcher looks in <gameDir>\bin next (process.rs, resolve_runtime_dir), so both builds use the same fallback.
Environment: LARP_DLSS_INT8_FG=1 was set in the PowerShell window only (process scope). Start every reference run from a window with the same LARP_* variables.
Paths page of the test launcher checked on 13 Dec 2026: VODKA Core, data and cache point into the build folder. Runtime page: 4/6 verified, SDL3 and MFG-Unlocker missing. Chris confirmed that the official install shows the same runtime state.
Frame generation: the MFG-Unlocker is not installed, so LARP_DLSS_INT8_FG=1 is needed for frame generation (streamline.rs, dlss_int8_fg). Reference runs use it. Chris plans to set it as a user variable.
Open: shader preparation, warm-up run, noise runs (two base runs, one official run). No game start with the test build yet.
Build folder setup: fork-tools/prepare-build.ps1 (copy lies in the test folder). Run it with -ResetData before every measured run.
Measure only after shader preparation (Full) and one discarded warm-up run per build.
Test machine: Windows PC, RTX 3070 (8 GB). Test folder: %USERPROFILE%\v-t (builds, logs, backup).
Official install: %LOCALAPPDATA%\VODKA. Its launcher keeps data, cache and launcher-config.json under %APPDATA%\app.skuza.vodka.
Each test build gets its own vodka-portable.txt, cache folder and data folder (copy of backup).

## Official reference

Official VODKA v0.7.0, measured by Chris on 13 Dec 2026 in the tuning work (private tuning repository, STATUS.md).
Settings: 2560x1440, DLSS Quality, preset M, frame generation 2x, cap 30, stream budget 3000, INT8 Auto - Precision, Ray Reconstruction off, LARP_DLSS_INT8_FG=1.
Real FPS per draw band: 26.5 (2.5-5k), 25.6 (5-7k), 22.8 (7-9k), 22.0 (9k+).
VRAM peak 6,943 MB of about 7,202 MB. 24 hitches in 9 minutes.
The base build of the fork must reach these numbers within its own run-to-run noise. This run replaces the separate sanity run of the official binary.
The numbers come from chat excerpts. Check them against the plan file when it is in the tuning repository.

## Branches

| Branch | Issue | State | Actions run | Result |
| --- | --- | --- | --- | --- |

State is one of: untested, kept, dropped. At most three branches are untested.

## Evidence fields for each reference run

- Scene or route
- GPU and settings
- Numbers before (base build) and after (fix build)
- Effect on the shader or pipeline cache
- Steps to reproduce
- Checks that ran
- Not tested (always AMD, Intel and the other NVIDIA generations)

## Runs

No runs yet.
