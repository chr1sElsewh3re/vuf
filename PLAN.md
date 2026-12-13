# Fork rules

This fork of skuza-oss/vodka is for personal use.
Read this file and QUEUE.md before any work.
The owner is Chris. Only Chris runs the game.

## Scope

- Fix GPU performance, CPU performance and shader issues only.
- Do not change features, the launcher or input.
- Test an existing upstream pull request before you write a new fix.
- The baseline for every comparison is the base tag as this fork builds it.

## Branches

- Do not commit to `main`. It mirrors upstream.
- `meta` is the default branch. It holds PLAN.md, QUEUE.md and `.github/workflows/build.yml`.
- Name each fix branch `fix/<issue number>-<short name>`.
- Start each fix branch from the base tag.
- Make one change per branch.
- Keep at most three branches untested.
- Rebase the open branches at each upstream release.
- Drop a fix that upstream has merged or adapted, as its changelog says.

## Roles

- The orchestrator checks upstream pull requests, writes the brief, settles disputes and reads the final diff.
- The builder writes the unit test as one commit and the fix as the next commit.
- The reviewer is a fresh agent. It sees only the issue and the diff.
- The reviewer checks correctness and the claim of the brief.
- The reviewer names the GPU-specific code paths that the diff touches.
- The builder and the reviewer go on until both agree. After three rounds the orchestrator decides.

## Tests

- GitHub Actions on Windows is the only test runner for the GPU and shader crates.
- If a fix changes a decision in code, add a unit test that fails before the fix and passes after it.
- If a fix changes only timing or thread behaviour, state in the brief that there is no unit test and give the reason.
- A shader fix must pass the build. Where a name lookup changes, cover it with a unit test.
- Do not delete or weaken a test.

## Build

- Start the workflow "Fork build" by hand for the branch.
- Enter a branch in QUEUE.md as untested only if the checks pass.
- If the reviewer cannot tell from the code that the test fails without the fix, run the workflow on the test commit alone. The checks must fail there.
- Check the zip against the SHA256SUMS.txt of the same run.

## Test build on the PC

- Chris downloads the artifact of the run from the Actions page.
- Chris runs `fork-tools/prepare-build.ps1` in the test folder with `-Name` and `-Artifact`.
- Each test build has its own `launcher-config.json`, `data` folder and `cache` folder inside its build folder.
- The paths page of the launcher must show VODKA Core, Data Directory and Shader Cache Directory inside the build folder.
- Do not accept an update in the launcher of a test build. The updater installs the official release.
- Do not edit key bindings in the launcher of a test build. The file `bindings.ini` in the game folder is shared.
- The same `LARP_*` environment variables must be set for the base build and the fix build.

## Reference run

- Run the shader preparation of the launcher once for each build.
- Do one warm-up run for each build and discard it.
- Run `prepare-build.ps1 -Name <name> -ResetData` before each measured run.
- Drive the same route with the same settings for the base build and the fix build.
- Read fps, ms per frame and the hitch lines from `logs\launcher.log` in the build folder.
- Read `crashes.log` and `stalls.log` from the `data` folder of the build.
- Measure VRAM with an external tool. The log has no VRAM peak.

## Code from other people

- Pin a cherry-picked pull request to its commit hash.
- Read the full diff, build scripts included.
- If a pull request does not apply cleanly on the base tag, say so. Chris decides whether to wait.

## Evidence

- Measure only as the section "Reference run" says.
- Record the evidence fields that QUEUE.md lists.
- A review shows that the code is sound. Only a reference run shows that the game is faster.
- Do not state a cause without the numbers it rests on. Without numbers, label it as an assumption.

## Upstream

- Rebase a kept fix onto the upstream main branch before a pull request.
- Only Chris opens pull requests upstream.
- State in the pull request body that an AI agent wrote the code.
