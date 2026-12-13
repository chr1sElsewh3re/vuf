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
`fork-tools/compare-runs.ps1` on the log of this run gives the same fps per band (lines of 2,500 draws/frame or more) and 25 hitches (whole session, world loading included). Compare the base build with that tool, not with the 24.
The base build of the fork must reach these numbers within its own run-to-run noise. This run replaces the separate sanity run of the official binary.
The numbers come from chat excerpts. Check them against the plan file when it is in the tuning repository.

## Branches

| Branch | Issue | State | Actions run | Result |
| --- | --- | --- | --- | --- |
| fix/1441-uploaded-slab-reuse | upstream PR #1441 | untested | 49126636473, success (checks and build), 20 minutes. Artifact vodka-win64-49126636473, 18 MB, expires 18 Dec 2026 | No reference run yet |
| fix/1141-fdiv-arcp | upstream PR #1141 | untested | 49126673853, success (checks and build), 24 minutes. Artifact vodka-win64-49126673853, 18 MB, expires 18 Dec 2026 | No reference run yet |
| fix/1276-dstorage-priority | upstream PR #1276 | untested | 49126729044, success (checks and build), 20 minutes. Artifact vodka-win64-49126729044, 18 MB, expires 18 Dec 2026 | No reference run yet |

State is one of: untested, kept, dropped. At most three branches are untested.

## Untested branches from upstream pull requests

Chris picked these three upstream pull requests on 13 Dec 2026. Each branch starts from v0.7.0 and holds the pull request's commit, cherry-picked with `-x`.
The orchestrator read each full diff. On 13 Dec 2026 the workflow "Fork build" passed on each branch (runs above): runtime checks 0 failed, the PR's own new tests included, and the portable zip built. The numbers below are the PR authors', not reference runs.
The zip hashes are not in the run logs. Check each zip against the SHA256SUMS.txt in its artifact on the PC.

| Branch | Upstream PR, pinned head | Claim | What to watch |
| --- | --- | --- | --- |
| fix/1441-uploaded-slab-reuse | skuza-oss/vodka#1441, 5b83f7d6672afaafb9eca4e6494d237c114c0aaf | Reuse freed VRAM slab ranges for uploaded buffer objects. Author (RTX 3060 Ti 8 GB): "title memory copies" 1,098 -> 698 MiB, peak 7,507 -> 7,146 MiB | "title memory copies" (Pool::Copies) over the drive, VRAM peak, any corrupted geometry. On by default; `LARP_UPLOADED_SLAB_REUSE=0` turns it off. Assumption: safe because a copy is dropped only after the lists that use it are reset (shadow.rs comments, not proven) |
| fix/1141-fdiv-arcp | skuza-oss/vodka#1141, 1dad346eb45023d4cc8e3c9d0a18097b679349c6 | Hardware reciprocal for `1.0/x` outside strict FP. Author (RTX 3060 8 GB): one compute shader 1.138 -> 0.731 ms per frame | Fps per draw band, picture (water, foam, sky). Changes the translator, so the whole shader cache rebuilds |
| fix/1276-dstorage-priority | skuza-oss/vodka#1276, 748793c1cb0c7095bb40a275d60f7b0c53e9e1a1 | Storage workers level with the list translators. Author (Ryzen 5600X): read status wait p90 990 -> 437 ms | Hitches, blurry roads while driving, fps in the dense bands (more CPU contention possible). `LARP_DSTORAGE_PRIORITY=normal` turns it off |

The review notes for these and the other candidates are in the project files (upstream-pr-candidates-2026-12-13.md), not in this repository.
Two candidates need no fork build and can be tried on the official build in the tuning work: #732 (`LARP_SEND_AS_PREPARED_MIN_WEIGHT=128`) and #1008 (close stand-in: `LARP_COMPACT_TEXTURES=always`).

## Built, waiting for an untested slot

Own fixes from the source audit (13 Dec 2026). Each branch starts from v0.7.0 with a test commit and a fix commit; a fresh reviewer agreed with each diff.
Both passed Fork build on 13 Dec 2026: branch check, runtime checks 0 failed (the new tests included), portable zip built.
Each enters the Branches table as untested when an upstream branch above is kept or dropped. If its artifact has expired by then, build the same branch again.

| Branch | Fix commit | Claim | Actions run | What to watch |
| --- | --- | --- | --- | --- |
| fix/audit-g2-split-barrier | 6c8b99a | A split barrier on a buffer waits at its second half only, not at both halves. Removes one global UAV barrier per barrier call that holds only first halves on buffers | 49140861869, success, 23 minutes. Artifact vodka-win64-49140861869, 18 MB, expires 18 Dec 2026. 8 new barrier tests pass | Fps per draw band, prep ms, hitches; any flicker or corruption |
| fix/audit-v1-list-card-constants | fa67892 | A released list's 1 MiB card constants chunk goes to the next list (heap piece) instead of a new committed allocation per list. Spares unused for 2 s are freed, at most 128 kept | 49140895126, success, 23 minutes. Artifact vodka-win64-49140895126, 18 MB, expires 18 Dec 2026. 4 new tests pass; the D3D12 test is ignored in CI | Bind pool MB in "card memory summary" (`compare-runs.ps1 -Pool Bind`), prep ms |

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
