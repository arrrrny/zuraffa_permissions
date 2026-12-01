This page dissects the single GitHub Actions workflow that gates every change to `zuraffa_permissions` — [`.github/workflows/test.yml`](.github/workflows/test.yml) — and the two shell scripts it leans on. Because this repository has **no consuming app**, CI is the only verifiable bar that keeps the fleet "healthy but unconsumed": it analyzes, tests, and dry-run-publishes every federated member at the current fleet version, enforces fleet parity, and runs the example app's headless tests. The three ideas that make this work are the **member matrix** (one job fanned out across five packages), the **publish dry-run** (validating publishable content without publishing), and **override stripping** (removing dev-only `dependency_overrides` so a fresh checkout resolves against the published fleet). Sources: [test.yml](.github/workflows/test.yml#L1-L23)

## Why a Single Ubuntu Lane

The workflow deliberately runs on one `ubuntu-latest` lane rather than an OS matrix. Nothing in the test suite is platform-conditional — the native adapters' Dart tests mock the method channel instead of branching on `Platform.is*`, so an ubuntu + macos matrix would buy nothing. The concurrency policy cancels in-progress runs for every branch except `master`, keeping the default branch's history authoritative while sparing CI minutes on rapid pushes. Sources: [test.yml](.github/workflows/test.yml#L11-L15), [test.yml](.github/workflows/test.yml#L30-L32)

## The Job Topology

Three jobs run in parallel: `fleet-parity`, `member` (the matrix), and `example`. The matrix is the heart of the gate, and the parity job is a fast, dependency-free guard that fails the build if any member drifts out of family.

```mermaid
flowchart TD
    A[push / pull_request] --> B[fleet-parity]
    A --> C[member matrix]
    A --> D[example]
    B --> B1[check_fleet_versions.sh]
    C --> C1[strip overrides]
    C1 --> C2[pub get]
    C2 --> C3[analyze]
    C3 --> C4[test -j 2]
    C4 --> C5[commit stripped state]
    C5 --> C6[pub publish --dry-run]
    D --> D1[strip overrides]
    D1 --> D2[flutter pub get]
    D2 --> D3[flutter analyze]
    D3 --> D4[flutter test --concurrency=2]
```

Sources: [test.yml](.github/workflows/test.yml#L34-L137)

## The Member Matrix

The `member` job uses a `strategy.matrix.include` list that pairs each package with the tool that drives it — `dart` for the pure-Dart app package, `flutter` for the platform interface and the three adapters. `fail-fast: false` ensures that one member's failure does not cancel the others, so a single run reports the full health of the fleet rather than stopping at the first red. Sources: [test.yml](.github/workflows/test.yml#L43-L59)

| Matrix member | Tool | Has `test/` | Gated by |
| --- | --- | --- | --- |
| `zuraffa_permissions` | dart | yes | analyze, test, dry-run |
| `zuraffa_permissions_platform_interface` | flutter | yes | analyze, test, dry-run |
| `zuraffa_permissions_android` | flutter | no | analyze, dry-run |
| `zuraffa_permissions_ios` | flutter | yes | analyze, test, dry-run |
| `zuraffa_permissions_macos` | flutter | yes | analyze, test, dry-run |

The matrix uses `include` (not a cross product of `member × tool`) precisely because each member has one correct tool; `include` appends one combination per entry. The `test` step guards the one member without a `test/` directory — `zuraffa_permissions_android` — by printing a notice and exiting 0, so analyze and the dry-run still gate it without inventing filler tests. Sources: [test.yml](.github/workflows/test.yml#L48-L92)

## Override Stripping

The committed pubspecs carry a `dependency_overrides:` section (for example the fleet-wide `xml: 7.1.0` pin, and in dev the sibling `path:` stanzas pointing outside the repo). Those overrides cannot resolve on a fresh CI checkout, so **every** job that resolves dependencies runs `./scripts/strip_dev_overrides.sh` first. The script deletes from the `dependency_overrides:` key to the next top-level key (or EOF) using an `awk` state machine, and it is idempotent: a pubspec with no overrides is reported as "nothing to strip" and left untouched. The deletion is **never committed** to the real branch — it exists only in the ephemeral CI working tree. Sources: [strip_dev_overrides.sh](scripts/strip_dev_overrides.sh#L1-L47), [test.yml](.github/workflows/test.yml#L16-L23)

```mermaid
flowchart LR
    A[committed pubspec with dependency_overrides] --> B[strip_dev_overrides.sh]
    B --> C{has dependency_overrides?}
    C -- no --> D[report: nothing to strip]
    C -- yes --> E[awk drops key..next top-level key]
    E --> F[pubspec resolves against published fleet]
```

The `awk` logic is the whole mechanism: `dropping` turns on at the `dependency_overrides:` line, turns off at the next non-indented, non-comment line, and every line is printed only while not dropping. Sources: [strip_dev_overrides.sh](scripts/strip_dev_overrides.sh#L20-L38)

## The Publish Dry-Run and the Dirty-Tree Fix

Stripping rewrites each member's `pubspec.yaml` on purpose, but `pub publish` refuses to run from a dirty git tree — it exits 65 with "checked-in files are modified in git." The dry-run step resolves this by committing the stripped state **locally** (never pushed) with a `zuraffa CI` identity, then running `pub publish --dry-run`. This validates the exact publishable content from a clean git state. Because pub strips `dependency_overrides` from the archive anyway, the committed-and-stripped tree is precisely what would be published, so the "modified in git" noise during the run is expected and the **exit code is what gates**. Sources: [test.yml](.github/workflows/test.yml#L94-L108)

| Symptom | Cause | Resolution |
| --- | --- | --- |
| `pub get` fails to resolve | dev-only overrides point outside repo | strip step runs first |
| `pub publish` exits 65 | stripped pubspec leaves tree dirty | local commit of stripped state |
| "modified in git" during dry-run | expected — pub ignores overrides | non-gating; exit code decides |
| member has no `test/` | `zuraffa_permissions_android` | step prints notice, exits 0 |

Sources: [test.yml](.github/workflows/test.yml#L68-L108)

## Fleet Parity Guard

The `fleet-parity` job runs `./scripts/check_fleet_versions.sh`, which fails — naming the offending member — unless three conditions hold: every member's `version` equals the fleet version read from `packages/zuraffa_permissions/pubspec.yaml`; the in-family constraints (`zuraffa`, `zuraffa_permissions`, `zuraffa_permissions_platform_interface`) all read `^<fleet version>`; and the root README install guide shows the same version. Because releases only move versions via the fleet mono bump, any drift here means a member was touched outside the family. Sources: [check_fleet_versions.sh](scripts/check_fleet_versions.sh#L1-L50), [test.yml](.github/workflows/test.yml#L35-L41)

## The Example App Lane

The `example` job strips overrides, then runs `flutter pub get`, `flutter analyze`, and headless `flutter test --concurrency=2` in `packages/zuraffa_permissions/example`. It exercises the outcome-matrix demonstrator (spec 007); the `integration_test/` variants need a device or simulator and stay out of CI. The concurrency cap of 2 on both the member and example test steps is a shared-host guard. Sources: [test.yml](.github/workflows/test.yml#L110-L137)

## Reproducing CI Locally

Because private repos may have no Actions budget, [scripts/local_ci.sh](scripts/local_ci.sh) runs the same gate locally without duplicating the workflow: it parses `.github/workflows/*` at run time, selects the workflow for the simulated event (default `pull_request`), and executes its jobs and steps in order. Edit the workflow and the local run changes with it — there is no second copy to drift. Use `--plan` to print every step, `--job <id>` to run one job, or `-v` to echo each command. Sources: [local_ci.sh](scripts/local_ci.sh#L1-L57)

## Where to Go Next

To understand the versioning rules the parity job enforces, read [Mono Versioning and Fleet Parity Enforcement](25-mono-versioning-and-fleet-parity-enforcement). For the publish-time counterpart to the dry-run, continue to [Release Pipeline: Preparation, Publish Order, and Post-Publish Steps](26-release-pipeline-preparation-publish-order-and-post-publish-steps). To run the gate before pushing, see [Verifying Changes Locally Without GitHub Actions](8-verifying-changes-locally-without-github-actions).