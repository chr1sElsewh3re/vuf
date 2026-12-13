# CLAUDE.md

This repository is a personal fork of skuza-oss/vodka.
The owner is Chris.
The fork holds fixes for GPU performance, CPU performance and shaders only.

## Start of every session

1. Read PLAN.md. It holds the rules.
2. Read QUEUE.md. It holds the state.
3. Tell Chris the state of the queue in three lines at most.
4. Ask Chris what he wants to do if he did not say it.

## Hard rules

- Do not commit to `main`. It mirrors upstream.
- Do not open, comment on or close a pull request or an issue in skuza-oss/vodka. Only Chris does that.
- Do not push to any repository other than this fork and the private tuning repository of Chris.
- Do not copy a file from the private tuning repository into this fork. Copy only numbers and short summaries, without user names and local paths.
- Do not change code outside the scope that PLAN.md gives.
- Do not state a performance result without numbers from a reference run that Chris did.
- Label each statement that you did not verify as an assumption.
- Update QUEUE.md when the state changes. A chat holds no state that the next session needs.
- End each commit message with the line "Written by Claude (AI agent) for Chris."

## Facts

- The default branch is `meta`. It holds this file, PLAN.md, QUEUE.md, `fork-tools/` and `.github/workflows/build.yml`.
- The base tag and the baseline build are in QUEUE.md.
- The workflow "Fork build" builds the portable Windows zip for one ref. It starts by hand.
- An agent in a cloud session can read the workflow runs with `gh run view`.
- An agent in a cloud session cannot download a build artifact. The download host is not on the network allowlist.
- No agent can run the game or use a GPU.
- The test PC is a Windows PC with an RTX 3070 (8 GB).
- The test folder on the PC is `%USERPROFILE%\v-t` with `builds`, `logs` and `backup`.
- An agent reaches the test folder only when Chris opens the session in the Claude desktop app on the PC and connects that folder.
- An agent has no shell on the PC. Chris runs each command there.

## Who does what

- Chris picks the issues, starts builds, sets up test builds, does the reference runs and opens upstream pull requests.
- The orchestrator is the main session. It follows the loop in PLAN.md.
- The builder is an Opus agent. It writes the unit test and the fix.
- The reviewer is a fresh agent. It sees only the issue and the diff.
