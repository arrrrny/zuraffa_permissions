# Changelog

## 8.0.0-dev.82 - 2027-01-02

- Lockstep 8.0.0-dev.82 release: `zorphy`/`zorphy_annotation ^5.0.1`, `zuraffa_core ^8.0.0-dev.82`, `zuraffa_ci ^1.5.16`, `zuraffa_mutation_gate ^0.20.7`, `zuraffa_mutation_test ^2.0.13`, Dart `^3.14.0`.

## Unreleased

- `MethodChannelPermissionAdapter` moved into this package and now classifies
  every boundary error with the v8 kernel taxonomy: a native
  `PlatformException` answers `unexpected` / `platform_channel_error` (it no
  longer maps `permission_denied` / `permanently_denied` to `policyDenied`, or
  `timeout` to `timeout`), and a missing native registration answers
  `not_found` / `platform_missing_plugin` (was `unexpected` /
  `missing_plugin`). Consumers that branched on the old `kind` / `code` pairs
  should match the taxonomy constants instead.

## 8.0.0-dev.72 - 2026-12-30

Release 8.0.0-dev.72: core/codegen 8.0.0-dev.72, zorphy 3.11.8, zuraffa_ci 1.5.13, mutation_test 2.0.11, mutation_gate 0.20.2

## 8.0.0-dev.70 - 2026-12-28

Mono-version alignment to 8.0.0-dev.70 (zuraffa_core ^8.0.0-dev.70, zorphy 3.11.7, zuraffa_ci 1.5.12, mutation_gate 0.20.1, mutation_test 2.0.9).

## 8.0.0-dev.66 - 2026-12-25

8.0.0-dev.66 train line (core/codegen/zuraffa/flutter dev.66), zorphy 3.11.4, mutation_gate 0.19.0, mutation_test 2.0.7, zuraffa_ci 1.5.8.

## 8.0.0-dev.63 - 2026-12-23

dev.63 release: zorphy 3.11.2, zuraffa_ci 1.5.7, mutation_test 2.0.5, mutation_gate 0.18.7

## 8.0.0-dev.61 - 2026-12-23

dev.61 release: zorphy 3.11.1, zuraffa_ci 1.5.5, mutation_test 2.0.4, mutation_gate 0.18.6

## 8.0.0-dev.60 - 2026-12-22

dev.60 release: zorphy 3.11.0, zuraffa_ci 1.5.4, mutation_test 2.0.3, mutation_gate 0.18.5

## 8.0.0-dev.59 - 2026-12-22

dev.59 release: zorphy 3.11.0, zuraffa_ci 1.5.4, mutation_test 2.0.3, mutation_gate 0.18.5

## 8.0.0-dev.58 - 2026-12-21

- Mono-version fleet alignment to 8.0.0-dev.58; internal dependencies refreshed; xml override 7.1.0.

## 8.0.0-dev.51 - 2026-12-18

8.0.0-dev.51: floor fleet interdependencies at 8.0.0-dev.51

## 8.0.0-dev.47 - 2026-12-17

8.0.0-dev.47: zorphy 3.9.6 line alignment

## 8.0.0-dev.46 - 2026-12-17

8.0.0-dev.46: carry the closed-upstream fix #2156 so locked consumers can proceed

## 8.0.0-dev.45 - 2026-12-17

Zuraffa 8.0.0-dev.45: zorphy ^3.9.5, zuraffa_core ^8.0.0-dev.45

## 8.0.0-dev.34 - 2026-12-13

- Family republished to pub.dev (dropped the pub.zuzu.dev hosted overrides) at 8.0.0-dev.34 (#23).

## 8.0.0-dev.33 - 2026-12-13

- Migrated the whole federated family to the Zuraffa v8 kernel: `zuraffa_core: ^8.0.0-dev.33` replaces `zuraffa`, and Zorphy models are regenerated as v3 archetypes (`.zorphy.dart` parts only, no `.g.dart`).
- `PermissionsModule implements ZfaModule` replaces the GetIt service locator; every port, repository and use case is constructor-injected.
- `PermissionPort` methods take a trailing `ZfaContext` and return `Result<T, AppFailure>`; native `PlatformException`s map to typed `AppFailure`s at the adapter boundary.
- `zorphy_annotation` is pinned to 3.6.0 while zuraffa_core 8.0.0-dev.34's generated `async_slice` predates its `toWire` contract.

## 7.6.1 - 2026-11-20

- Fleet alignment to 7.6.1 and pub.dev 160/160 pana compliance.

## 7.3.8 - 2026-11-07

- `PermissionService` now consults the platform port factory registered by a federated platform package (`setPlatformPermissionPortFactory`, the pattern `zuraffa_permissions_macos` already calls from `registerWith`) instead of hardcoding `InMemoryPermissionAdapter` — without the factory the constructor produced a no-op adapter, so apps that never injected a port never actually requested permissions from the OS.

## 7.3.2 - 2026-10-31

Mono-version fleet alignment to 7.3.2: outbound send port lands in zuraffa_intents (shareText/shareFiles behind ShareIntentService); the whole family ships at one version.

## 7.3.0 - 2026-10-28

- Mono-version fleet alignment: the whole zuraffa family ships at 7.3.0 together with the core.
- `zuraffa` dependency constraints unified to ^7.3.0; cross-family constraints move with the release.
- Fleet-wide `dependency_overrides: xml: 7.1.0`; README install guides refreshed to 7.3.0.

## 1.0.1

### Changed

- **iOS and macOS plugins migrated to Swift Package Manager (SPM)**
  ([issue #6](https://github.com/arrrrny/zuraffa_permissions/issues/6)). The
  two Apple adapters now ship a `Package.swift` and are consumed as SPM
  products instead of CocoaPods pods, and the contract tests assert the SPM
  product name. The example's iOS deployment target moves to 15.6, which the
  zuraffa SPM packages require.

### Added

- Publish pipeline adopted from the zikzak_inappwebview flow: `scripts/prepare_for_publish.sh`,
  `scripts/publish.sh`, `scripts/push_to_master.sh` and `PUBLISH.md`.

## 1.0.0

- **Built on Zuraffa**: the package now builds on the published `zuraffa`
  framework (^6.1.0) instead of a local path checkout (issue #668, part of
  EPIC #214).
- **Permission & role domain objects** (FR-001): `Permission`, `Role`,
  `UserPermission`, `UserRole` and `RolePermission` are Zuraffa (Zorphy)
  entities with unique or composite identifiers and JSON round-trip support.
- **Persistence through Zuraffa layers** (FR-002): datasource contracts +
  `Data*Repository` implementations for the five new aggregates, with a
  pure-Dart `InMemoryPermissionStore` default so access control tests
  without a platform.
- **Business logic through Zuraffa use cases** (FR-003): `CheckPermissionUseCase`,
  `ListUserPermissionsUseCase`, `AssignRoleToUserUseCase`,
  `RemoveRoleFromUserUseCase`, `GrantPermissionToUserUseCase`,
  `RevokePermissionFromUserUseCase`, `GrantPermissionToRoleUseCase`,
  `CreatePermissionUseCase`, `CreateRoleUseCase` — all resolved from GetIt
  via `registerPermissionDependencies` (FR-004).
- **Publish-ready** (FR-005): version 1.0.0, MIT LICENSE, repository/topics
  metadata for publication under the `zuzu.dev` publisher.
- Existing consumers keep the unchanged `PermissionPort` / `PermissionService`
  / scope registry API — no breaking changes (FR-006).

## 0.1.0

- Initial release: typed permission requests for the Zuraffa ecosystem.
- `PermissionStatus` with exactly six states; eleven zero-config built-in
  scopes (camera, microphone, photos, location family, notifications,
  contacts, tracking, and more) plus custom scope registration with a
  duplicate guard.
- Idempotent `request()` semantics: already-decided scopes return their
  status unchanged, and permanently denied never re-prompts.
- `PermissionService` facade over the `PermissionPort` seam, with typed
  fail-fast errors for unknown scopes.
- `registerPermissionDependencies` GetIt composition root: port, service,
  and permission-scope use cases wired as lazy singletons; accepts an
  injected custom adapter or factory-supplied port.
- Pure-Dart `InMemoryPermissionAdapter` for tests and previews.
- Built with the zfa TDD discipline: 26 behaviors PROVEN, mechanical
  mutation sweep 25/25 killed (quality A), real-device verified on macOS,
  Android, and iOS.
- Platform implementations ship in federated packages
  (`zuraffa_permissions_android`, `_ios`, `_macos`) over
  `zuraffa_permissions_platform_interface`.
