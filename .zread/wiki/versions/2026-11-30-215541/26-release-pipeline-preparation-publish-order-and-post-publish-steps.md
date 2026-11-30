Releasing `zuraffa_permissions` is not a single `pub publish` — it is a **five-package, dependency-ordered, mono-versioned fleet release** in which every package must land on pub.dev at the same version, in an order that satisfies the resolvers of the packages that depend on it, and only after a parity gate has proven the whole fleet agrees. This page documents the three executable stages (`prepare_for_publish.sh` → `publish.sh` → `push_to_master.sh`), the reason the publish order is what it is, the mono-version contract enforced by `check_fleet_versions.sh`, and the dev-override stripping that lets CI and the dry-run resolve against the published fleet. It is the release-specific companion to [Mono Versioning and Fleet Parity Enforcement](25-mono-versioning-and-fleet-parity-enforcement) and [CI Anatomy: Member Matrix, Dry Runs, and Override Stripping](27-ci-anatomy-member-matrix-dry-runs-and-override-stripping); those pages own the parity theory and the CI matrix respectively, while this page owns the end-to-end release sequence.
Sources: [PUBLISH.md](PUBLISH.md#L1-L39), [publish.sh](scripts/publish.sh#L1-L31)

## The Five-Stage Pipeline at a Glance

The pipeline is a strict sequence: a human writes release notes, a preparation script rewrites the fleet to a single version on a throwaway branch, a publish script walks the packages in dependency order, and a post-publish script folds the branch back into `master` with a tag. The canonical workflow is enumerated in `PUBLISH.md` and mirrored by the scripts themselves, so the documentation and the automation cannot drift apart silently.

```mermaid
flowchart TD
    A["1. Write ## <version> entry at TOP of root CHANGELOG.md"] --> B["2. prepare_for_publish.sh <version>"]
    B --> B1["create publish-<version> branch (clean tree required)"]
    B1 --> B2["bump all 5 package versions + align ^ constraints"]
    B2 --> B3["propagate CHANGELOG entry into all 5 packages"]
    B3 --> B4["commit: Prepare for publishing version X"]
    B4 --> C["3. git push origin publish-<version>"]
    C --> D["4. publish.sh"]
    D --> D1["per package: dart pub publish --dry-run, then --force"]
    D1 --> D2["poll pub.dev until version propagates (max 5 min)"]
    D --> E["5. push_to_master.sh -f"]
    E --> E1["git merge --no-ff publish branch into master"]
    E1 --> E2["git tag <version>; git push origin master --tags"]
    E2 --> E3["delete publish branch (local + remote)"]
```

The stages divide cleanly by responsibility, and each stage is a single script with a single job. The table below is the contract an operator relies on; the "Restore dev" stage is intentionally a no-op because the committed state is already publishable.

| Stage | Command | Responsibility | Notes |
| --- | --- | --- | --- |
| Prepare | `./scripts/prepare_for_publish.sh <version>` | Branch, bump 5 versions + `^` constraints, propagate CHANGELOG, commit | Requires clean tree; semver `X.Y.Z` enforced |
| Publish | `bash scripts/publish.sh` | Dry-run + `--force` per package in order, wait for propagation | Needs `flutter`/`dart` on PATH; 10–30 min total |
| Post-publish | `./scripts/push_to_master.sh -f` | Merge `--no-ff` to master, tag, push, delete branch | `-f` skips the interactive confirm |
| Restore dev | `./scripts/restore_dev_setup.sh` | None | Prints "Nothing to restore" — overrides are dev-only |

Sources: [PUBLISH.md](PUBLISH.md#L16-L29), [restore_dev_setup.sh](scripts/restore_dev_setup.sh#L1-L7), [prepare_for_publish.sh](scripts/prepare_for_publish.sh#L50-L53)

## Why the Publish Order Is Not Alphabetical

The publish order is a **topological sort of the in-family dependency graph**, not a convenience ordering. pub resolves a package's hosted dependencies at publish time, so a package cannot be published (or even dry-run) until every in-family package it constrains already exists on pub.dev at a satisfying version. The app-facing package `zuraffa_permissions` depends only on the *external* family core `zuraffa` and therefore has no in-family prerequisite — it publishes first. The platform interface depends on the app package, so it publishes second. The three native adapters depend on **both** the app package and the platform interface, so they publish last.

```mermaid
flowchart LR
    Z["zuraffa (external core, ^VERSION)"] --> APP["1. zuraffa_permissions"]
    APP --> PI["2. zuraffa_permissions_platform_interface"]
    APP --> AND["3. zuraffa_permissions_android"]
    APP --> IOS["4. zuraffa_permissions_ios"]
    APP --> MAC["5. zuraffa_permissions_macos"]
    PI --> AND
    PI --> IOS
    PI --> MAC
```

The dependency edges are declared verbatim in each package's `pubspec.yaml`: the app package lists `zuraffa: ^7.6.1` and nothing else in-family; the platform interface lists `zuraffa_permissions: ^7.6.1`; each adapter lists both `zuraffa_permissions: ^7.6.1` and `zuraffa_permissions_platform_interface: ^7.6.1`. The publish script hard-codes the resulting order and its header comment states the reason explicitly — "app package first: the federated adapters declare it as a hosted dependency."

| # | Package | In-family dependencies | Why this position |
| --- | --- | --- | --- |
| 1 | `zuraffa_permissions` | none (only external `zuraffa`) | Leaf of the family graph; everything else needs it |
| 2 | `zuraffa_permissions_platform_interface` | `zuraffa_permissions` | Needs the app package resolvable first |
| 3 | `zuraffa_permissions_android` | app + platform_interface | Needs both predecessors on pub.dev |
| 4 | `zuraffa_permissions_ios` | app + platform_interface | Same as Android |
| 5 | `zuraffa_permissions_macos` | app + platform_interface | Same as Android |

Sources: [publish.sh](scripts/publish.sh#L3-L9), [zuraffa_permissions/pubspec.yaml](packages/zuraffa_permissions/pubspec.yaml#L9-L12), [zuraffa_permissions_platform_interface/pubspec.yaml](packages/zuraffa_permissions_platform_interface/pubspec.yaml#L13-L17), [zuraffa_permissions_android/pubspec.yaml](packages/zuraffa_permissions_android/pubspec.yaml#L21-L25), [PUBLISH.md](PUBLISH.md#L8-L13)

## Stage 1 — Preparation: One Version Across the Fleet

`prepare_for_publish.sh` is the stage that makes the release *mono-versioned*. It accepts the target version as an argument (or reads the current app-package version if omitted), rejects anything that is not strict `X.Y.Z` semver, refuses to run against a dirty working tree, and creates a `publish-<version>` branch. It then rewrites **all five** package `pubspec.yaml` files to that version and aligns every in-family caret constraint to `^<version>` with a targeted `sed` that only touches lines beginning with `zuraffa_permissions: ^`. The result is a fleet that is internally consistent by construction, not by manual editing.

The second half of preparation is **changelog propagation**. The script extracts the `## <version>` block from the root `CHANGELOG.md` with an `awk` state machine and prepends it to each package's `CHANGELOG.md` — unless that package already contains a `## <version>` heading, in which case it is skipped. If the root entry is missing, it synthesizes a minimal entry from the last commit subject so the package changelogs are never left without a matching version. Everything is then staged and committed as `Prepare for publishing version <version>`.

| File | Before (example) | After `prepare_for_publish.sh 7.6.1` |
| --- | --- | --- |
| `packages/*/pubspec.yaml` `version:` | `7.6.0` | `7.6.1` |
| `packages/*/pubspec.yaml` `zuraffa_permissions: ^` | `^7.6.0` | `^7.6.1` |
| `packages/zuraffa_permissions/pubspec.yaml` `zuraffa: ^` | `^7.6.0` | `^7.6.1` (via fleet bump) |
| `packages/*/CHANGELOG.md` | no `## 7.6.1` | root `## 7.6.1` block prepended |

Sources: [prepare_for_publish.sh](scripts/prepare_for_publish.sh#L7-L31), [prepare_for_publish.sh](scripts/prepare_for_publish.sh#L33-L52), [CHANGELOG.md](CHANGELOG.md#L1-L3), [packages/zuraffa_permissions/CHANGELOG.md](packages/zuraffa_permissions/CHANGELOG.md#L1-L3)

## Stage 2 — Publish: Dry-Run, Force, and Wait for Propagation

`publish.sh` iterates the hard-coded `PACKAGES_IN_ORDER` array and, for each package, reads the version straight from that package's `pubspec.yaml`. Before doing anything it queries the pub.dev JSON API and **skips any package whose version is already published** — this makes the script safely re-runnable after a partial failure. For a package that still needs publishing it runs `dart pub publish --dry-run` as a gate (any failure aborts the whole run with a non-zero exit), then `dart pub publish --force`.

The critical, easily-missed step is the **propagation wait**. Because the next package in the order declares the just-published package as a hosted dependency, the script polls `https://pub.dev/api/packages/<pkg>` up to 30 times at 10-second intervals — a five-minute ceiling per package — until the new version is visible. Without this wait, a dependent's dry-run could resolve against a stale pub.dev index and fail. This is why `PUBLISH.md` warns operators to allow 10–30 minutes for the full run.

```mermaid
sequenceDiagram
    participant S as publish.sh
    participant API as pub.dev API
    participant D as dart pub
    loop each package in PACKAGES_IN_ORDER
        S->>API: GET /api/packages/<pkg>
        alt version already on pub.dev
            S->>S: print "already on pub.dev — nothing to do"
        else version missing
            S->>D: pub publish --dry-run (abort on failure)
            S->>D: pub publish --force (abort on failure)
            loop up to 30 times, 10s apart
                S->>API: poll until version appears
            end
        end
    end
```

Sources: [publish.sh](scripts/publish.sh#L9-L30), [PUBLISH.md](PUBLISH.md#L19-L28)

## Stage 3 — Post-Publish: Merge, Tag, Push, Delete

`push_to_master.sh` closes the release. It discovers the `publish-*` branch (the first one matching), derives the version from the branch name, and — unless invoked with `-f` — asks for interactive confirmation. It refuses to proceed if the branch has no commits beyond `master` (`git rev-list master..$BRANCH` must be non-empty). It then checks out `master`, performs a **no-ff merge** so the release is a distinct, reviewable merge commit, tags the merge with the bare version (`git tag <version>`), and pushes `master` together with tags in one `git push origin master --tags`. With `-f` it additionally deletes the publish branch locally and on the remote, leaving no release branch behind.

The repository's real history confirms this shape: the log shows a cadence of `chore(fleet): mono-version alignment to X` commits, and the existing tags (`1.0.1`, `v0.1.0`) are the markers the post-publish step would produce. The merge commit message is fixed as `Merge publish-<version> into master`, which makes release merges greppable in history.

Sources: [push_to_master.sh](scripts/push_to_master.sh#L6-L23), [PUBLISH.md](PUBLISH.md#L20-L29)

## The Mono-Version Contract and the Parity Gate

Every package in the fleet — and the external `zuraffa` core — shares **one version number**. Versions are never bumped by hand inside this repo; they move only via the fleet mono bump (`../zuraffa/scripts/update_fleet.sh <version>`), and any drift means a member was touched outside the family and must not be published. `check_fleet_versions.sh` is the executable form of that contract (spec 1205 FR-11 / US5): it reads the fleet version from the app package and then fails — naming the offending member — unless all of the following hold.

| Check | What it verifies | Fails with |
| --- | --- | --- |
| Member versions | all 5 `pubspec.yaml` `version:` equal the fleet version | `member <m> is at <v>, fleet is at <V>` |
| Family core constraint | app package pins `zuraffa: ^<V>` | `no longer constrains the family core` |
| App constraint | all 4 other members pin `zuraffa_permissions: ^<V>` | `no longer constrains zuraffa_permissions` |
| Interface constraint | the 3 adapters pin `zuraffa_permissions_platform_interface: ^<V>` | `no longer constrains ... platform_interface` |
| README install guide | `README.md` shows `zuraffa_permissions: ^<V>` | `README install guide does not show the fleet version` |

The README check is not cosmetic: the install guide is the only version an app author sees, so the gate forces it to move in the *same change* as any version bump. As of this writing the guide still shows `zuraffa_permissions: ^7.3.2` while the fleet sits at `7.6.1` — precisely the drift this gate is designed to catch and name, and the reason `PUBLISH.md` states the README "MUST be updated to that release version in the same change." The full rationale for mono-versioning lives in [Mono Versioning and Fleet Parity Enforcement](25-mono-versioning-and-fleet-parity-enforcement).

Sources: [check_fleet_versions.sh](scripts/check_fleet_versions.sh#L1-L51), [README.md](README.md#L34-L49), [PUBLISH.md](PUBLISH.md#L36-L38)

## Dev Overrides and the Strip Step

A subtle hazard of federated repos is the `dependency_overrides` section. In this repo the **committed** overrides are a single fleet-wide pin — `xml: 7.1.0` — present in every package and in the example, whose purpose is to keep graphs that still transitively pull the abandoned `minio` (xml 6.x) resolving cleanly. Sibling *path* overrides are deliberately **never committed**: pub does not strip `dependency_overrides` from the published archive, so a `path: ../../../zuraffa` stanza would ship inside the archive; local sibling resolution is expected to ride a gitignored `pubspec_overrides.yaml` instead (no such file is currently present, and `.gitignore` does not list it, so the committed state is already the publishable state).

`strip_dev_overrides.sh` exists for the CI and local-build path: it deletes the entire `dependency_overrides:` block (from the key to the next top-level key or EOF) from every member and example pubspec so a fresh checkout resolves against the **published** fleet rather than unresolvable sibling paths. The deletion is never committed — it is throwaway working state. `restore_dev_setup.sh` is correspondingly a no-op that prints "Nothing to restore," because there is no path↔versioned conversion to undo. The example app is never published at all: its `pubspec.yaml` carries `publish_to: 'none'`.

| Artifact | Override content | Published? | Handling |
| --- | --- | --- | --- |
| 5 member `pubspec.yaml` | `xml: 7.1.0` only | Yes | Stripped by CI before resolve; ignored by pub for hosted deps |
| `example/pubspec.yaml` | `xml: 7.1.0` | No (`publish_to: 'none'`) | Stripped by CI; example never published |
| `pubspec_overrides.yaml` (dev) | sibling paths | Never committed | Gitignored; the only place sibling paths belong |

Sources: [strip_dev_overrides.sh](scripts/strip_dev_overrides.sh#L3-L47), [restore_dev_setup.sh](scripts/restore_dev_setup.sh#L1-L7), [zuraffa_permissions/pubspec.yaml](packages/zuraffa_permissions/pubspec.yaml#L31-L34), [zuraffa_permissions_platform_interface/pubspec.yaml](packages/zuraffa_permissions_platform_interface/pubspec.yaml#L19-L25), [example/pubspec.yaml](packages/zuraffa_permissions/example/pubspec.yaml#L1-L48)

## The CI Gate as the Release Bar

Because this repo has no consuming app, CI is the *verifiable* bar that keeps the fleet "healthy but unconsumed": the `test.yml` workflow runs a `fleet-parity` job (`check_fleet_versions.sh`) plus a `member` matrix that, per package, strips dev overrides, runs `pub get` → `analyze` → `test`, and finishes with a `dart`/`flutter pub publish --dry-run`. The dry-run step commits the stripped pubspec locally (never pushed) because pub refuses to publish from a dirty tree — validating the exact publishable content from a clean git state. This means a release that passes CI has already proven every package is publishable at the fleet version before `publish.sh` ever contacts pub.dev. The matrix anatomy, the local-commit trick, and the override-stripping rationale are documented in full in [CI Anatomy: Member Matrix, Dry Runs, and Override Stripping](27-ci-anatomy-member-matrix-dry-runs-and-override-stripping); running the same gate on a laptop is covered by [Verifying Changes Locally Without GitHub Actions](8-verifying-changes-locally-without-github-actions).

One fleet rule from `AGENTS.md` governs the *content* of a release: publishing without a dependency bump is a no-op. Before any release, resolve the lockfile, align declared caret constraints to what actually resolved, and file a chore issue for every upgrade `pub outdated` reports as held back — the publish continues, but the held upgrades must be recorded so the release is not silently stale.

Sources: [test.yml](.github/workflows/test.yml#L6-L23), [test.yml](.github/workflows/test.yml#L34-L108), [AGENTS.md](AGENTS.md#L239-L279)

## Pre-Release Checklist and Troubleshooting

The pipeline is deterministic, so most failures are diagnosable from the stage that aborted. The checklist below is the AIDA "action" — the ordered steps an operator runs — and the table maps the common failure signatures to their cause and fix.

1. Write the `## <version>` entry at the **top** of the root `CHANGELOG.md`.
2. Run the fleet mono bump so all members and the external `zuraffa` core share the version, and update the README install guide in the same change.
3. `./scripts/prepare_for_publish.sh <version>` → `git push origin publish-<version>`.
4. `bash scripts/publish.sh` (allow 10–30 min for propagation waits).
5. `bash scripts/push_to_master.sh -f`.

| Symptom | Cause | Fix |
| --- | --- | --- |
| `Working tree is dirty - commit or stash first` | Uncommitted changes at prepare time | Commit or stash, then re-run |
| `Branch publish-<v> already exists` | Leftover branch from a prior attempt | Delete the branch or use a new version |
| `Version must be semver (X.Y.Z)` | Non-strict version argument | Pass `X.Y.Z` (no `v` prefix, no pre-release) |
| `fleet parity FAIL: member <m> is at <v>` | A member drifted from the fleet version | Re-run the fleet mono bump; never hand-edit one member |
| `README install guide does not show the fleet version` | README lags the bump | Update README install guide in the same change |
| `Dry-run failed for <pkg>` | Unresolvable dep or dirty tree in dry-run | Fix the dependency; CI dry-run should already have caught it |
| `<pkg> <v> is already on pub.dev - nothing to do` | Re-run after partial publish | Safe to ignore; script continues |
| `No publish-* branch found` (post-publish) | Prepare never ran, or branch deleted | Run prepare first, or pass the correct branch |

Sources: [prepare_for_publish.sh](scripts/prepare_for_publish.sh#L7-L23), [check_fleet_versions.sh](scripts/check_fleet_versions.sh#L22-L48), [publish.sh](scripts/publish.sh#L16-L22), [push_to_master.sh](scripts/push_to_master.sh#L6-L14), [PUBLISH.md](PUBLISH.md#L23-L29)

## Where to Go Next

Having followed a release end to end, the natural next reads are the pages that own the pieces this pipeline leans on: [Mono Versioning and Fleet Parity Enforcement](25-mono-versioning-and-fleet-parity-enforcement) for the theory behind the single version number, [CI Anatomy: Member Matrix, Dry Runs, and Override Stripping](27-ci-anatomy-member-matrix-dry-runs-and-override-stripping) for the per-member gate that proves publishability, and [Monorepo Layout: Five Packages and Their Responsibilities](7-monorepo-layout-five-packages-and-their-responsibilities) for why the dependency graph has the shape it does. To understand what the adapters actually register when they publish, see [Federated Registration: From registerWith() to the Default Port](12-federated-registration-from-registerwith-to-the-default-port).