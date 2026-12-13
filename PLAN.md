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
- `meta` is the default branch. It holds PLAN.md, QUEUE.md, `fork-tools/` and `.github/workflows/build.yml`.
- Name each fix branch `fix/<issue number>-<short name>`.
- Start each fix branch from the base tag.
- Make one change per branch.
- A commit message holds no Claude session link.
- Keep at most three branches untested.
- Rebase the open branches at each upstream release.
- Drop a fix that upstream has merged or adapted, as its changelog says.

## Roles

- The orchestrator checks upstream pull requests, writes the brief, settles disputes and reads the final diff line by line.
- The builder writes the unit test as one commit and the fix as the next commit. A fix without a unit test (see Tests) is one commit.
- The reviewer is a fresh agent. It sees only the issue and the diff.
- The reviewer checks correctness and the claim of the brief.
- The reviewer names the GPU-specific code paths that the diff touches.
- The builder and the reviewer go on until both agree. After three rounds the orchestrator decides.

## Code

- The brief names each function the fix touches that runs per draw or per frame.
- The brief names the existing helpers that the fix should use.
- Change only the lines the fix needs. Do not refactor, rename or reformat other code, except to move a decision into a function a unit test can call.
- Add no allocation, lock, resource creation or release per draw or per frame that the old code did not have. If the fix needs it, the brief says so and gives the reason.
- The fix commit message has a line that starts with `Cost:`. It states the calls, allocations and locks that the fix adds or removes per draw and per frame. If there are none, write `Cost: none per draw or per frame`.
- The reviewer checks that line against the diff and the functions the brief names. A new call there that the line does not list fails the review.
- The reviewer names any cheaper design it sees. The orchestrator decides whether the builder changes the fix.
- If the orchestrator takes a cheaper design after the reference run, the branch needs a new reference run.

## Tests

- GitHub Actions on Windows is the only test runner for the GPU and shader crates.
- If a fix changes a decision in code, add a unit test that fails before the fix and passes after it.
- If a fix changes only timing or thread behaviour, state in the brief that there is no unit test and give the reason. The fix commit message then has a line that starts with `No unit test:` and gives the reason.
- A shader fix must pass the build. Where a name lookup changes, cover it with a unit test. Otherwise the fix commit message has a `No unit test:` line.
- Do not delete or weaken a test.

## Build

- Start the workflow "Fork build" by hand for the branch.
- Fork build first runs `fork-tools/check-branch.ps1` from meta. It checks the rules of Branches, Code, Tests and Scope that the commits show. The run stops if one fails.
- Then it runs the checks of `scripts/check.ps1`, the unit tests included.
- Enter a branch in QUEUE.md as untested only if both pass.
- If the reviewer cannot tell from the code that the test fails without the fix, run the workflow on the test commit alone, given by its full 40-character hash. The branch check passes there; the unit tests must fail.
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
- Compare the base run and the fix run with `fork-tools/compare-runs.ps1 -Base <log> -Fix <log>`, with `-Pool <name>` for a fix that targets one memory pool.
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
