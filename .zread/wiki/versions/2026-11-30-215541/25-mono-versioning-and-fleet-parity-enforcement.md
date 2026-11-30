Every package in this repository carries **one shared version number**, and a single shell gate proves that no member has drifted from it. This page explains the mono-versioning contract, the four conditions the parity check enforces, how a bump propagates across the five federated packages, and where the enforcement runs. It is the "why is there a version-check script and what does it actually guard" reference for contributors and release operators.

Sources: [check_fleet_versions.sh](scripts/check_fleet_versions.sh#L1-L13), [PUBLISH.md](PUBLISH.md#L38-L38)

## The Mono-Versioning Contract

Mono versioning means the app package and all four federated members — `zuraffa_permissions`, `zuraffa_permissions_platform_interface`, `zuraffa_permissions_android`, `zuraffa_permissions_ios`, and `zuraffa_permissions_macos` — always declare the **same** `version:` in their `pubspec.yaml`. At the time of writing that shared version is `7.6.1`, visible identically across all five manifests. The number is not chosen per-package; it is inherited from the wider **zuraffa fleet**, and the canonical way to move it is the fleet-level bump tool `../zuraffa/scripts/update_fleet.sh <version>`, invoked from outside this repository. Because releases only ever move versions through that fleet mono bump, any disagreement between members is by definition a mistake — a member edited outside the family — and must never be published.

Sources: [zuraffa_permissions/pubspec.yaml](packages/zuraffa_permissions/pubspec.yaml#L1-L12), [zuraffa_permissions_platform_interface/pubspec.yaml](packages/zuraffa_permissions_platform_interface/pubspec.yaml#L1-L17), [zuraffa_permissions_android/pubspec.yaml](packages/zuraffa_permissions_android/pubspec.yaml#L1-L25), [check_fleet_versions.sh](scripts/check_fleet_versions.sh#L11-L13)

The mono version is more than a label: it is threaded through the **in-family dependency constraints** so the packages can only ever resolve against each other at the matching release. The app package pins the family core `zuraffa: ^7.6.1`; the platform interface pins `zuraffa_permissions: ^7.6.1`; and each native adapter pins both `zuraffa_permissions: ^7.6.1` and `zuraffa_permissions_platform_interface: ^7.6.1`. This produces a fully closed constraint graph where every edge is a caret on the one fleet version.

Sources: [zuraffa_permissions/pubspec.yaml](packages/zuraffa_permissions/pubspec.yaml#L9-L12), [zuraffa_permissions_platform_interface/pubspec.yaml](packages/zuraffa_permissions_platform_interface/pubspec.yaml#L13-L17), [zuraffa_permissions_android/pubspec.yaml](packages/zuraffa_permissions_android/pubspec.yaml#L21-L25), [zuraffa_permissions_ios/pubspec.yaml](packages/zuraffa_permissions_ios/pubspec.yaml#L20-L24), [zuraffa_permissions_macos/pubspec.yaml](packages/zuraffa_permissions_macos/pubspec.yaml#L20-L24)

## What the Parity Check Enforces

The entire contract is verified by `scripts/check_fleet_versions.sh`, a `set -e` bash script that reads the fleet version from the app package and then asserts four independent conditions, failing with the name of the offending member. The script derives the reference version by grepping `version:` out of `packages/zuraffa_permissions/pubspec.yaml`, so the app package is the single source of truth for "what version the fleet is on."

Sources: [check_fleet_versions.sh](scripts/check_fleet_versions.sh#L20-L27)

The four gates map directly to the four ways drift can enter the repository, summarized below.

| # | Condition | What it protects | Failure message shape |
| --- | --- | --- | --- |
| 1 | Every member's `version:` equals the fleet version | Mono version agreement | `member <name> is at X, fleet is at Y` |
| 2 | App package constrains `zuraffa: ^<fleet>` | Family core alignment | `no longer constrains the family core` |
| 3 | Members constrain `zuraffa_permissions: ^<fleet>` and `zuraffa_permissions_platform_interface: ^<fleet>` | In-family dependency graph | `no longer constrains ... at ^<fleet>` |
| 4 | Root `README.md` install guide shows `^<fleet>` | Docs match the shipped version | `README install guide does not show the fleet version` |

Sources: [check_fleet_versions.sh](scripts/check_fleet_versions.sh#L29-L48)

Condition 1 loops over the hard-coded `MEMBERS` list and compares each member's parsed version to the reference; condition 2 and 3 use anchored `grep -q` patterns (`^  zuraffa: \^$VERSION$` and friends) so a constraint that merely *contains* the version but is not exactly the caret form still fails. Condition 4 is the one most often forgotten: it greps the root `README.md` for `zuraffa_permissions: ^<fleet>` and fails if the install snippet lags. This is a live example of the check's value — the committed README currently shows `^7.3.2` while the fleet sits at `7.6.1`, which is precisely the drift condition 4 exists to catch before publish.

Sources: [check_fleet_versions.sh](scripts/check_fleet_versions.sh#L29-L48), [README.md](README.md#L34-L48)

## How a Bump Propagates

A version change is never hand-edited across five files. `scripts/prepare_for_publish.sh <version>` performs the mono bump mechanically: it validates the argument is semver `X.Y.Z`, creates a `publish-<version>` branch, then loops over the five packages rewriting both `version:` and the in-family `zuraffa_permissions: ^` constraint to the new version with `sed`. It also propagates the matching `## <version>` entry from the root `CHANGELOG.md` into each package changelog, and commits the result. This guarantees conditions 1–3 of the parity check stay satisfied by construction, leaving only the README (condition 4) as a manual step the operator must update "in the same change as any version bump."

Sources: [prepare_for_publish.sh](scripts/prepare_for_publish.sh#L14-L52), [PUBLISH.md](PUBLISH.md#L16-L21)

The flow below shows how the mono bump, the parity gate, and the publish order interlock. The app package is always first because the federated adapters declare it as a hosted dependency, so it must exist on pub.dev before they can resolve.

```mermaid
flowchart TD
    A["Fleet bump: update_fleet.sh &lt;version&gt;"] --> B["prepare_for_publish.sh &lt;version&gt;"]
    B --> C["Rewrite version: + in-family ^constraints in 5 pubspecs"]
    C --> D["Propagate CHANGELOG entry to each package"]
    D --> E["Update README install guide to ^version"]
    E --> F["check_fleet_versions.sh (4 gates)"]
    F -->|fail| G["Named offending member — block"]
    F -->|pass| H["publish.sh in order: app -> platform_interface -> android -> ios -> macos"]
    H --> I["push_to_master.sh: merge, tag, push"]
```

Sources: [prepare_for_publish.sh](scripts/prepare_for_publish.sh#L25-L52), [publish.sh](scripts/publish.sh#L9-L29), [push_to_master.sh](scripts/push_to_master.sh#L6-L23)

## Where Enforcement Runs

The parity check is wired as its own CI job, `fleet-parity`, in `.github/workflows/test.yml`. It runs on `ubuntu-latest`, checks out the repo, and executes `./scripts/check_fleet_versions.sh` as a single step — a fast, dependency-free gate that runs before the per-member analyze/test/dry-run matrix. The workflow comment states the intent explicitly: because this repo has no consuming app, CI is the verifiable bar that keeps it "healthy but unconsumed," and the fleet parity check is named as one of the required signals alongside per-member analysis and the example app's headless tests.

Sources: [test.yml](.github/workflows/test.yml#L34-L41), [test.yml](.github/workflows/test.yml#L6-L15)

The same gate can be run locally without GitHub Actions via `scripts/local_ci.sh`, which parses the workflow files at run time and executes the jobs and steps in order rather than duplicating them — so the local run and CI cannot drift. This matters because the private repos have no Actions budget; `local_ci.sh` gives "is the fleet parity green?" a real answer on the developer's machine.

Sources: [local_ci.sh](scripts/local_ci.sh#L1-L12)

## Version Resolution vs. Dev Overrides

One subtlety sits underneath the version story: the committed pubspecs carry dev-only `dependency_overrides` (for example the fleet-wide `xml: 7.1.0` pin) that must not be published, and CI cannot resolve sibling `path:` overrides on a fresh checkout. `scripts/strip_dev_overrides.sh` removes the entire `dependency_overrides:` section before CI runs `pub get`, and `restore_dev_setup.sh` is a no-op because this repo publishes straight from its committed state. The key point for mono versioning is that these overrides never touch the `version:` fields or the in-family `^` constraints — they are orthogonal to parity — which is why stripping them leaves the four parity conditions intact.

Sources: [strip_dev_overrides.sh](scripts/strip_dev_overrides.sh#L1-L38), [restore_dev_setup.sh](scripts/restore_dev_setup.sh#L1-L7), [test.yml](.github/workflows/test.yml#L68-L73)

## Where to Go Next

Having seen how the fleet stays version-locked, continue with the release mechanics in [Release Pipeline: Preparation, Publish Order, and Post-Publish Steps](26-release-pipeline-preparation-publish-order-and-post-publish-steps), or the broader gate in [CI Anatomy: Member Matrix, Dry Runs, and Override Stripping](27-ci-anatomy-member-matrix-dry-runs-and-override-stripping). For the local verification loop that runs these checks, see [Verifying Changes Locally Without GitHub Actions](8-verifying-changes-locally-without-github-actions), and for the package responsibilities behind the versioned members, see [Monorepo Layout: Five Packages and Their Responsibilities](7-monorepo-layout-five-packages-and-their-responsibilities).