GitHub Actions is billing-blocked on this repository's private remotes: every workflow run terminates in roughly three seconds with **zero steps executed**, so a red check on a pull request carries no signal at all. The verifiable bar for "is this change healthy?" therefore has to run on your own machine. This page explains the one command that reproduces the CI gate locally — `scripts/local_ci.sh` — how it stays faithful to the real workflow without becoming a second copy of it, what it deliberately refuses to fake, and how to read its report. It is the practical companion to the release and CI internals documented in [Mono Versioning and Fleet Parity Enforcement](25-mono-versioning-and-fleet-parity-enforcement) and [CI Anatomy: Member Matrix, Dry Runs, and Override Stripping](27-ci-anatomy-member-matrix-dry-runs-and-override-stripping).

Sources: [local_ci.sh](scripts/local_ci.sh#L1-L12), [AGENTS.md](AGENTS.md#L153-L173)

## The Core Idea: Parse the Workflow, Don't Duplicate It

The central design decision is that `local_ci.sh` is **not a hand-maintained mirror** of the CI gate. It reads `.github/workflows/*` at run time, selects the workflow whose triggers match the event you are simulating (default `pull_request`), and executes that workflow's jobs and steps in declared order. Because there is only one source of truth — the YAML file — editing the workflow immediately changes what the local run does. There is no second copy to drift out of sync. The script is a thin Bash wrapper that locates the repository root and then hands the real work to an embedded Python 3 program that contains a small, purpose-built YAML reader and a workflow interpreter.

Sources: [local_ci.sh](scripts/local_ci.sh#L58-L76), [local_ci.sh](scripts/local_ci.sh#L2097-L2120)

The following diagram traces the path from invocation to verdict. Each node is a stage the embedded interpreter passes through; the branch on the right is the honesty layer that reports what could not be reproduced rather than guessing a value.

```mermaid
flowchart TD
    A["./scripts/local_ci.sh [flags]"] --> B["Locate repo root<br/>(LOCAL_CI_ROOT / git / fallback)"]
    B --> C["Parse .github/workflows/*<br/>at run time"]
    C --> D{"Event matches<br/>a workflow?"}
    D -- "no" --> E["error: no gate to run"]
    D -- "yes" --> F["Expand strategy.matrix<br/>(cross product + include/exclude)"]
    F --> G["For each job, each step in order"]
    G --> H["Resolve ${{ ... }} expressions"]
    H --> I{"Needs GitHub context<br/>or a uses: action?"}
    I -- "yes" --> J["SKIP / assert / note<br/>— print the reason"]
    I -- "no" --> K["Run the step command<br/>(secrets masked to ***)"]
    K --> L{"Exit 0?"}
    L -- "yes" --> M["✓ ran"]
    L -- "no" --> N{"Failure only in<br/>gitignored paths?"}
    N -- "yes" --> O["⚠ LOCAL-ONLY<br/>(--strict counts it)"]
    N -- "no" --> P["✗ failed"]
    J --> Q["Summary + exit code"]
    M --> Q
    O --> Q
    P --> Q
```

Sources: [local_ci.sh](scripts/local_ci.sh#L1028-L1062), [local_ci.sh](scripts/local_ci.sh#L1399-L1437)

## The Command Surface

The wrapper exposes a compact set of flags, all parsed in a single loop before the interpreter runs. `--plan` (aliased `--dry-run`) prints every step that *would* execute and then stops without running anything; `--list` prints the workflows, their triggers, and their jobs and exits; `--job <id>`, `--event <name>`, and `--workflow <path>` narrow or redirect the run; `--keep-going` continues past the first failure; `-v`/`--verbose` echoes each command; and two honesty controls, `--strict` and `--allow-outside-clone`, tighten or relax the local-only heuristics.

| Flag | Effect | When to reach for it |
|------|--------|----------------------|
| *(none)* | Run every job of the `pull_request` workflow in order | The default pre-commit gate |
| `--plan` / `--dry-run` | Print each step and its command, execute nothing | Inspecting what CI *would* do |
| `--list` | List workflows, triggers, and jobs, then exit | Discovering job ids in this repo |
| `--job <id>` | Run a single job by its id (e.g. `member`, `example`) | Iterating on one failing lane |
| `--event push` | Simulate the `push`-triggered workflow instead | Verifying the master/main path |
| `--workflow <path>` | Force a specific workflow file | Testing a workflow you are editing |
| `--keep-going` | Do not stop at the first failure | Collecting all failures in one pass |
| `-v` / `--verbose` | Echo each command before running it | Debugging the interpreter's choices |
| `--strict` | Count local-only failures as real failures | Reproducing CI exactly |
| `--allow-outside-clone` | Run steps that would `git clone` over an existing sibling | Rare; overriding the clone guard |

Sources: [local_ci.sh](scripts/local_ci.sh#L2032-L2066), [AGENTS.md](AGENTS.md#L160-L168)

## What the Gate Actually Runs

The repository ships a single workflow, `test.yml`, and its three jobs are exactly what a local run reproduces. Understanding them tells you what "green locally" actually certifies. The `fleet-parity` job runs `check_fleet_versions.sh`; the `member` job fans out over a five-entry matrix (one Dart member plus four Flutter members) doing `pub get`, `analyze`, `test`, and a `publish --dry-run`; the `example` job runs the outcome-matrix app's headless widget tests. Notably, `zuraffa_permissions_android` has no `test/` directory yet, and the workflow's `test` step is written to exit cleanly in that case — analyze and the dry-run still gate that member.

| Job | Matrix / scope | Steps (in order) | What it certifies |
|-----|----------------|------------------|-------------------|
| `fleet-parity` | single | `check_fleet_versions.sh` | Mono versions agree, family constraints read `^<fleet>`, README install guide matches |
| `member` | 5 members × tool | checkout → flutter-action → strip overrides → `pub get` → `analyze` → `test` → `publish --dry-run` | Each package analyzes, tests, and is publishable at the fleet version |
| `example` | single | checkout → flutter-action → strip overrides → `pub get` → `analyze` → `flutter test --concurrency=2` | The example app's headless widget tests pass |

Sources: [test.yml](.github/workflows/test.yml#L34-L108), [test.yml](.github/workflows/test.yml#L110-L137)

The matrix uses `strategy.matrix.include` with `fail-fast: false`, and the interpreter expands it as a true cross product — merging `include` entries into matching combinations and applying `exclude` as GitHub does — so the local `member` job runs five labelled combos such as `member [matrix: member=zuraffa_permissions, tool=dart]`. Test concurrency is pinned to 2 everywhere (`dart test -j 2`, `flutter test --concurrency=2`) as a shared-host guard; this is a fleet-wide rule, not a local quirk.

Sources: [local_ci.sh](scripts/local_ci.sh#L1056-L1066), [AGENTS.md](AGENTS.md#L217-L229)

## The Dev-Overrides Interplay

A subtlety that trips up first-time local runs is the committed `dependency_overrides` in each pubspec. Those overrides point at sibling working copies **outside** this repository (`path: ../../../zuraffa`) and cannot resolve on a fresh checkout, so the `member` and `example` jobs run `strip_dev_overrides.sh` first and resolve against the published fleet. That script deletes the `dependency_overrides:` block from every member pubspec (and each example) in place, and the deletion is never committed — it is dev-only state. On your own machine the same script runs as part of the local gate, so your working tree's pubspecs get rewritten during a run; this is expected, and `restore_dev_setup.sh` confirms there is nothing to undo because this repo publishes straight from its committed state.

Sources: [test.yml](.github/workflows/test.yml#L17-L23), [strip_dev_overrides.sh](scripts/strip_dev_overrides.sh#L1-L47), [restore_dev_setup.sh](scripts/restore_dev_setup.sh#L1-L7)

## What It Reproduces — and What It Refuses to Fake

The interpreter's guiding principle is that it never guesses a value it cannot know; when something is unreproducible it **prints the reason and skips**, so the report is honest about where local and CI diverge. The most important divergences for this repository are the platform (CI is `ubuntu-latest`, you are on macOS — the step *set* is identical, the platform is not) and GitHub context. Toolchain `uses:` actions such as `subosito/flutter-action@v2` are not executed; instead they become a **version assertion** against your locally installed `flutter`/`dart`, and no-op actions like `checkout`/`cache` are simply noted.

| Aspect | In CI | Locally | How the gap is surfaced |
|--------|-------|---------|-------------------------|
| OS | `ubuntu-latest` (Linux) | your host (macOS) | Printed at startup: "Step set identical, platform not" |
| `${{ secrets/inputs/vars/steps/github.event.* }}` | resolved by GitHub | no context | Step SKIPPED with reason — never a guessed value |
| Toolchain `uses:` (flutter-action, …) | installs the tool | asserted against local tool version | ✓ checked/pinned, or skipped by name |
| `container:` jobs | run in the image | run on host toolchain | Noted per job |
| `strategy.matrix` | expanded by GitHub | cross product + include/exclude | Expanded identically |
| `continue-on-error: true` | advisory | advisory | ⚠ advisory, as in CI |
| Cargo cross `--target` | runner toolchain | needs a local toolchain carrying every target | used via rustup proxy, or SKIPPED with `rustup target add …` |

Sources: [local_ci.sh](scripts/local_ci.sh#L26-L55), [AGENTS.md](AGENTS.md#L175-L211), [local_ci.sh](scripts/local_ci.sh#L974-L992)

## Supplying Secrets for Real

Secrets are the one piece of GitHub context you *can* supply locally, because you — the operator — actually hold the value. Two mechanisms feed them in: `LOCAL_CI_SECRET_<NAME>=… ./scripts/local_ci.sh` sets one secret directly, and `LOCAL_CI_SECRETS="<NAME>,…"` reads each named value from your ambient environment. A listed name with no backing value is treated as a misconfiguration: it is named at startup and the secret stays blanked, never invented. The report records which secrets resolved for real and which were blanked — **names are printed, values never are**, and any value a step tries to print is masked to `***` in both the echoed and captured output, exactly as GitHub masks it in a run log. Resolution is case-insensitive, matching GitHub's own behaviour.

Sources: [local_ci.sh](scripts/local_ci.sh#L374-L426), [local_ci.sh](scripts/local_ci.sh#L1690-L1714), [AGENTS.md](AGENTS.md#L182-L189)

## Reading the Verdict: Local-Only Failures and Exit Status

The report distinguishes four failure-adjacent states so you never mistake a host artifact for a broken change. A step that exits non-zero but mentions **only** gitignored or untracked paths is reported as **LOCAL-ONLY** — CI's clean checkout does not contain those paths, so it is not a CI failure — and `--strict` reclassifies it as a real failure when you want an exact reproduction. A `continue-on-error` failure (step- or job-level) is **advisory**, precisely as in CI. A genuine failure is **failed**. The final summary line tallies ran / checked / skipped / advisory / local-only / failed, and the process exits `0` only when every executed step passed, `1` otherwise (with `2` reserved for argument and setup errors).

Sources: [local_ci.sh](scripts/local_ci.sh#L1399-L1437), [local_ci.sh](scripts/local_ci.sh#L1666-L1687), [local_ci.sh](scripts/local_ci.sh#L2154-L2158)

```mermaid
flowchart LR
    subgraph "Step outcome taxonomy"
      R["✓ ran<br/>exit 0"]
      A["⚠ advisory<br/>continue-on-error"]
      L["⚠ local-only<br/>gitignored paths only"]
      F["✗ failed<br/>real CI failure"]
    end
    L -- "--strict" --> F
    R --> Z["exit 0"]
    A --> Z
    F --> ONE["exit 1"]
```

Sources: [local_ci.sh](scripts/local_ci.sh#L995-L1000), [local_ci.sh](scripts/local_ci.sh#L2069-L2071)

## A Practical Loop

For day-to-day work the loop is short: run `--plan` once to confirm the interpreter picked the workflow and job set you expect, run the full gate, and when a single lane fails, re-run just that job with `--job member --keep-going -v` to see every command and every failure in one pass. Because the gate reads the workflow live, a change to `test.yml` is reflected on the very next invocation — there is nothing to regenerate.

Sources: [local_ci.sh](scripts/local_ci.sh#L2044-L2058), [AGENTS.md](AGENTS.md#L170-L173)

## Where to Go Next

Now that you can reproduce the gate locally, the surrounding pages explain the machinery it exercises. Read [Mono Versioning and Fleet Parity Enforcement](25-mono-versioning-and-fleet-parity-enforcement) for why `check_fleet_versions.sh` guards the mono version, then [CI Anatomy: Member Matrix, Dry Runs, and Override Stripping](27-ci-anatomy-member-matrix-dry-runs-and-override-stripping) for the full anatomy of the workflow the local run mirrors. To understand the packages the `member` matrix iterates over, see [Monorepo Layout: Five Packages and Their Responsibilities](7-monorepo-layout-five-packages-and-their-responsibilities), and for the test layers the `test` steps invoke, continue to [Test Strategy: In-Memory Doubles, Widget Tests, and Device Integration Tests](23-test-strategy-in-memory-doubles-widget-tests-and-device-integration-tests).