# Chore Assessment: held upgrades after the 8.0.0-dev.47 release

- **Slug**: held-upgrades-8.0.0-dev.47
- **Created**: 2026-12-17
- **Source**: https://github.com/arrrrny/zuraffa_permissions/issues/33
- **Verdict**: in scope
- **Size**: small (a decision record; no package can move from this repo)

## Report

The 8.0.0-dev.47 pre-release survey (`dart pub outdated`) listed five packages
whose available upgrade the resolution refuses. All five are **Latest-only**
(none is Resolvable), so the issue asks for one decision per package.

## Per-package decisions

| package | current → latest | held by | decision |
|---|---|---|---|
| `material_color_utilities` | 0.13.0 → 0.13.1 | Flutter SDK exact pin (`packages/flutter/pubspec.yaml`) | accept the hold — moves only with a Flutter SDK upgrade |
| `test` | 1.32.0 → 1.34.0 | Flutter SDK `flutter_test` pin on `test_api` | accept — revisit when the SDK pin moves |
| `test_api` | 0.7.14 → 0.7.16 | same SDK pin | accept |
| `test_core` | 0.6.20 → 0.6.22 | follows `test` | accept |
| `xml` | 7.1.0 → 7.2.0 | fleet-wide override policy | keep 7.1.0 — policy, not drift |

## Evidence

`dart pub outdated` (workspace, after `flutter pub get`):

```
dev_dependencies:
test                      *1.32.0  *1.32.0  *1.32.0  1.34.0
zuraffa_mutation_gate     *0.11.1  *0.11.1  0.12.0   0.12.0

transitive dependencies:
material_color_utilities  *0.13.0  *0.13.0  *0.13.0  0.13.1

transitive dev_dependencies:
test_api                  *0.7.14  *0.7.14  *0.7.14  0.7.16
test_core                 *0.6.20  *0.6.20  *0.6.20  0.6.22
xml                       *7.1.0 (overridden)  *7.1.0 (overridden)  *7.1.0 (overridden)  7.2.0 (overridden)
```

The holders, Flutter 3.50.1:

```
packages/flutter/pubspec.yaml:20:  material_color_utilities: 0.13.0
packages/flutter_test/pubspec.yaml:21:  test_api: 0.7.14
```

`test` 1.34.0 is refused by the SDK pin (probe: temporarily set
`test: ^1.34.0`, `dart pub get`, then reverted):

```
Note: test_api is pinned to version 0.7.14 by flutter_test from the flutter SDK.
Because zuraffa_permissions_platform_interface depends on flutter_test from sdk
which depends on test_api 0.7.14, test_api 0.7.14 is required.
So, because zuraffa_permissions depends on test ^1.34.0 which depends on
test_api 0.7.16, version solving failed.
```

`xml` 7.2.0 *does* resolve on this host (probe: temporarily set the override to
7.2.0 → `! xml 7.2.0 (overridden)`, `Got dependencies!`, then reverted), but its
pubspec declares Dart `^3.14.0` against this workspace's declared `^3.11.0`
(`^3.13.1` in the example), and the pin is fleet policy: kept at 7.1.0.

Observed while surveying but not in the issue's list, so left untouched:
`zuraffa_mutation_gate` 0.11.1 → 0.12.0 (Resolvable) and the example's
`cupertino_icons` 1.0.9 → 2.0.0 (Resolvable).

## Constitution Check

- **III. Test-First (NON-NEGOTIABLE)**: a pubspec comment changes no behavior,
  so there is no new behavior to drive red-first. No test is weakened, skipped
  or deleted.

## Affected Paths

- `pubspec.yaml` (root) — the xml override comment.
- `packages/zuraffa_permissions/pubspec.yaml` — the `test` comment.
- `packages/zuraffa_permissions/example/pubspec.yaml` — the `flutter`
  (`material_color_utilities`) and xml override comments.

## Proposed Approach

Document each hold next to its declaration; change no version. `pubspec.lock`
is gitignored in this repo, so no lockfile ships.

## Verification

- `dart pub get` → `Got dependencies!`
- `dart analyze --fatal-infos` → `No issues found!`
- `dart test -j 2` in `packages/zuraffa_permissions` → 54 passed
- `./scripts/check_fleet_versions.sh` → pre-existing red on master too:
  `packages/zuraffa_permissions_platform_interface/pubspec.yaml constrains
  zuraffa_permissions at '^8.0.0-dev.34', expected ^8.0.0-dev.47` (unrelated to
  this change; not fixed here)
