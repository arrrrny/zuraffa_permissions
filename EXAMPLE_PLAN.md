---
schema_version: 1
repo: arrrrny/zuraffa_permissions
layout: federated-plugin
primary_package: zuraffa_permissions@8.0.0-dev.66
generated_from_commit: 11efa3a
existing_example_status: partial
packages:
  - name: zuraffa_permissions
    path: packages/zuraffa_permissions
    kind: flutter
    example_dir: packages/zuraffa_permissions/example
    entrypoint: packages/zuraffa_permissions/example/lib/main.dart
  - name: zuraffa_permissions_platform_interface
    path: packages/zuraffa_permissions_platform_interface
    kind: dart
    example_dir: packages/zuraffa_permissions_platform_interface/example
    entrypoint: packages/zuraffa_permissions_platform_interface/example/bin/zuraffa_permissions_platform_interface_example.dart
  - name: zuraffa_permissions_android
    path: packages/zuraffa_permissions_android
    kind: flutter
    example_dir: packages/zuraffa_permissions_android/example
    entrypoint: packages/zuraffa_permissions_android/example/test/example_verification_test.dart
  - name: zuraffa_permissions_ios
    path: packages/zuraffa_permissions_ios
    kind: flutter
    example_dir: packages/zuraffa_permissions_ios/example
    entrypoint: packages/zuraffa_permissions_ios/example/test/example_verification_test.dart
  - name: zuraffa_permissions_macos
    path: packages/zuraffa_permissions_macos
    kind: flutter
    example_dir: packages/zuraffa_permissions_macos/example
    entrypoint: packages/zuraffa_permissions_macos/example/test/example_verification_test.dart
total_requirements: 10
---

# Example Plan — zuraffa_permissions

## 1. Package Mission, Ecosystem Role & Repo Rules

- **Mission**: Typed runtime permission requests (`check` / `request` / `openSettings`) across 11 built-in scopes plus a full Zorphy v3 RBAC layer (`Permission`, `Role`, `UserPermission`, `UserRole`, `RolePermission` + repositories and use cases) behind a pure-Dart `PermissionPort` with federated OS adapters.
- **Ecosystem role**: Federated Flutter plugin workspace (`zuraffa_permissions_workspace`, version `8.0.0-dev.66`, Dart SDK `^3.11.0`, mono-version policy). App-facing `zuraffa_permissions` (endorses `_android`, `_ios`, `_macos` via `default_package`) and the 3 OS adapters depend on `zuraffa_permissions_platform_interface` and `zuraffa_core`. Consumed by `zuraffa_notifications`.
- **Package & barrel inventory**:
  - `zuraffa_permissions` (`packages/zuraffa_permissions`) — barrel: `lib/zuraffa_permissions.dart` (52 primary symbols + 40 Zorphy companions across 7 parents).
  - `zuraffa_permissions_platform_interface` (`packages/zuraffa_permissions_platform_interface`) — barrels: `lib/zuraffa_permissions_platform_interface.dart` (3 primary symbols), `lib/testing.dart` (1 primary symbol).
  - `zuraffa_permissions_android` (`packages/zuraffa_permissions_android`) — barrel: `lib/zuraffa_permissions_android.dart` (1 primary symbol).
  - `zuraffa_permissions_ios` (`packages/zuraffa_permissions_ios`) — barrel: `lib/zuraffa_permissions_ios.dart` (1 primary symbol).
  - `zuraffa_permissions_macos` (`packages/zuraffa_permissions_macos`) — barrel: `lib/zuraffa_permissions_macos.dart` (1 primary symbol).
  - CLI executables: none (`executables: []`, `bin_files: []` across all 5 packages).
- **Mandatory repo rules** (from `AGENTS.md`, `README.md`, and `~/.agents/AGENTS.md`):
  - Mono version policy: all 5 federated members share ONE version (`8.0.0-dev.66`); enforced by `scripts/check_fleet_versions.sh`.
  - No committed `dependency_overrides` inside `packages/zuraffa_permissions/example/pubspec.yaml` (federated manifest gate rejects them; `resolution: workspace` resolves local siblings).
  - Zorphy/zfa CLI generation rule: RBAC and permission entities are Zorphy v3 archetypes with `*.zorphy.dart` parts — never hand-write `$Entity` or hand-edit `*.zorphy.dart`.
  - macOS surface notes: notifications use `UNUserNotificationCenter`; camera and location are unsupported on macOS desktop and report `denied` without prompting, as does any unknown scope.
  - Test concurrency cap: `flutter test --concurrency=2` and `dart test -j 2`.
  - Spelling rule: GitHub owner is `arrrrny` (exactly four `r`s).

## 2. Current Example Audit & Pub.dev Compliance Gap

`packages/zuraffa_permissions/example/` already hosts a substantial 12-file, 1,763-line **outcome-matrix demonstrator** (`lib/main.dart`, 7 `lib/src/*` files, 2 `test/*` files, 2 `integration_test/*` files) with `publish_to: none` and `resolution: workspace`. However:
- **Already covered** (7 / 52 primary symbols in `zuraffa_permissions.dart`): `BuiltInPermissionScopes`, `InMemoryPermissionAdapter`, `Permission`, `PermissionRequestResult`, `PermissionScope`, `PermissionService`, `PermissionStatus`.
- **Missing** (45 / 52 primary symbols in `zuraffa_permissions.dart`, plus **0%** across `zuraffa_permissions_platform_interface` and all 3 OS adapters): `PermissionScopeRegistry`, `PermissionPort`, platform port registry helpers, `MethodChannelPermissionAdapter`, `PermissionsModule`, all RBAC entities/keys/stores/data sources/repositories/use cases, `zuraffa_permissions_platform_interface.dart`, `testing.dart`, and `_android` / `_ios` / `_macos`.
- **Manifest drift**: `packages/zuraffa_permissions/example/pubspec.yaml` declares stale constraints `zuraffa_permissions*: ^8.0.0-dev.63` (packages are `8.0.0-dev.66`) and `zuraffa_core: ^8.0.0-dev.45`, and sets `environment.sdk: ^3.13.1` while the packages declare `^3.11.0`. Root `example/` holds only a stub `README.md`.

| Check | Current State | Required Target | Gap? |
| ----- | ------------- | --------------- | ---- |
| Example directory location | Present at `packages/zuraffa_permissions/example/` (12 Dart files); **0 Dart files** in all 4 sibling packages' `example/` | Pub.dev-discoverable runnable `example/` inside each publishable package | **Yes (Siblings)** |
| `example/pubspec.yaml` | App-facing uses `publish_to: none` + `resolution: workspace` (`pubspec_uses_local_path: false` in scanner), stale `^8.0.0-dev.63` constraints; missing in all 4 siblings | Fresh version constraints + `publish_to: none` + workspace/local path resolution in every sibling | **Yes** |
| `example/README.md` | App-facing describes Matrix/Live tabs only (19 lines, no RBAC/assertion table); 4 siblings have 11-line stubs | Full feature × surface × assertion table + run commands | **Yes** |
| Entrypoint (`lib/main.dart` / `bin/*_example.dart`) | App-facing `lib/main.dart` present (1,763 lines total across 12 files); missing in 4 siblings | Complete self-verifying demos covering all 5 packages | **Yes (Siblings)** |
| Headless verification test (Flutter/plugins) | App-facing has `test/outcome_matrix_test.dart` & `test/widget_test.dart`; missing in 4 siblings | `example/test/example_verification_test.dart` passing under `flutter test --concurrency=2` | **Yes** |
| Primary API coverage | `zuraffa_permissions.dart`: **7 / 52**; `platform_interface`: **0 / 3**; `testing.dart`: **0 / 1**; OS adapters: **0 / 3** | 100% of primary, RBAC, contract, testing, and Zorphy companion symbols | **Yes** |

### Federated Package Audit Table

| Publishable Package | Path | Example Dir | Current Dart Files | Barrels | How Exercised in Plan |
| ------------------- | ---- | ----------- | ------------------ | ------- | --------------------- |
| `zuraffa_permissions` | `packages/zuraffa_permissions` | `packages/zuraffa_permissions/example` | 12 (1,763 lines) | `zuraffa_permissions.dart` | Existing outcome-matrix app + extended `example_verification_test.dart` (`REQ-01..REQ-03`, `REQ-07..REQ-10`) |
| `zuraffa_permissions_platform_interface` | `packages/zuraffa_permissions_platform_interface` | `packages/zuraffa_permissions_platform_interface/example` | 0 | `zuraffa_permissions_platform_interface.dart`, `testing.dart` | Pure-Dart runnable script + `PermissionPlatformConformanceSubject` (`REQ-04`, `REQ-05`) |
| `zuraffa_permissions_android` | `packages/zuraffa_permissions_android` | `packages/zuraffa_permissions_android/example` | 0 | `zuraffa_permissions_android.dart` | Headless `flutter test` with `TestDefaultBinaryMessengerBinding` on `MethodChannel('zuraffa_permissions')` (`REQ-06`) |
| `zuraffa_permissions_ios` | `packages/zuraffa_permissions_ios` | `packages/zuraffa_permissions_ios/example` | 0 | `zuraffa_permissions_ios.dart` | Headless `flutter test` with `TestDefaultBinaryMessengerBinding` on `MethodChannel('zuraffa_permissions')` (`REQ-06`) |
| `zuraffa_permissions_macos` | `packages/zuraffa_permissions_macos` | `packages/zuraffa_permissions_macos/example` | 0 | `zuraffa_permissions_macos.dart` | Headless `flutter test` with `TestDefaultBinaryMessengerBinding` on `MethodChannel('zuraffa_permissions')` (`REQ-06`) |

## 3. Execution & Verification Harness

Exact commands `package-example-build` must run to bootstrap, analyze, format, and verify every package example offline and deterministically:

```bash
# App-facing primary pub.dev example (workspace-resolved)
cd packages/zuraffa_permissions/example
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --concurrency=2 test/outcome_matrix_test.dart test/widget_test.dart test/example_verification_test.dart

# Platform interface pure-Dart example (wire status + conformance subject)
cd ../../zuraffa_permissions_platform_interface/example
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart run bin/zuraffa_permissions_platform_interface_example.dart

# Endorsed OS adapters (Android / iOS / macOS — fake MethodChannel offline)
for pkg in zuraffa_permissions_android zuraffa_permissions_ios zuraffa_permissions_macos; do
  cd "../../$pkg/example"
  flutter pub get
  dart format --output=none --set-exit-if-changed .
  flutter analyze --fatal-infos
  flutter test --concurrency=2 test/example_verification_test.dart
done
```

- **Exit-code & output contract**: Prints `[PASS] REQ-XX: <title>` for each requirement, `[WORKAROUND arrrrny/<repo>#N]` or `[BLOCKED arrrrny/<repo>#N]` if an issue was filed, and ends with `ALL CHECKS PASSED` (exit 0). Any unexpected assertion failure exits non-zero.
- **Offline determinism strategy**:
  - Runtime permission checks/requests/settings run against `InMemoryPermissionAdapter` (11 × 6 outcome matrix) and fake `MethodChannel('zuraffa_permissions')` handlers installed via `TestDefaultBinaryMessengerBinding`.
  - RBAC storage runs entirely in-memory via `InMemoryPermissionStore` and its 5 typed data sources.
  - Device-only `integration_test/` suites stay excluded from the headless offline gate.

## 4. Exhaustive Requirements Matrix

| ID | Package / Barrel | Feature Area | Public Surface | Core Assertions | Status |
| -- | ---------------- | ------------ | -------------- | --------------- | ------ |
| REQ-01 | `zuraffa_permissions` / `zuraffa_permissions.dart` | Outcome-matrix app, manifest audit & core scopes | `BuiltInPermissionScopes`, `InMemoryPermissionAdapter`, `PermissionService`, `PermissionScope`, `PermissionStatus`, `PermissionRequestResult` | All 11 built-in scopes transition check → request → openSettings; stale constraints noted | PASS |
| REQ-02 | `zuraffa_permissions` / `zuraffa_permissions.dart` | Custom scope registry & platform port registry | `PermissionScopeRegistry`, `PermissionPort`, `permissionPlatformPorts`, `registerPlatformPermissionPort`, `resetPlatformPermissionPort`, `clearPlatformPermissionPort`, `defaultPermissionPort` | Custom scope registration; register/reset/clear platform port lifecycle | PASS |
| REQ-03 | `zuraffa_permissions` / `zuraffa_permissions.dart` | `MethodChannelPermissionAdapter` offline | `MethodChannelPermissionAdapter` | Encodes check/request/openSettings calls and decodes statuses/errors on fake channel | PASS |
| REQ-04 | `zuraffa_permissions_platform_interface` / `zuraffa_permissions_platform_interface.dart` | Platform wire status & default fallback | `PermissionWireStatus`, `ZuraffaPermissionsPlatform`, `DefaultZuraffaPermissionsPlatform` | Wire round-trip across every status; default returns undetermined/false safely | PASS |
| REQ-05 | `zuraffa_permissions_platform_interface` / `testing.dart` | Platform conformance suite | `PermissionPlatformConformanceSubject` | Conformance subject passes against fake and default platform implementations | PASS |
| REQ-06 | `zuraffa_permissions_android`, `_ios`, `_macos` | Endorsed OS adapters offline registration | `ZuraffaPermissionsAndroid`, `ZuraffaPermissionsIOS`, `ZuraffaPermissionsMacOS` | `registerWith()` binds `MethodChannel('zuraffa_permissions')` & handles macOS unsupported desktop scopes | PASS |
| REQ-07 | `zuraffa_permissions` / `zuraffa_permissions.dart` | Zorphy v3 RBAC entities, composite keys & companions | `Permission`, `Role`, `UserPermissionKey`, `UserPermission`, `UserPermissionKeyField`, `UserRoleKey`, `UserRole`, `UserRoleKeyField`, `RolePermissionKey`, `RolePermission`, `RolePermissionKeyField` (+ 40 companions) | Wire round-trip, composite key equality, field descriptors, patches, mocks & lenses | PASS |
| REQ-08 | `zuraffa_permissions` / `zuraffa_permissions.dart` | In-memory RBAC store & typed data sources | `InMemoryPermissionStore`, `InMemoryStoreOps`, `InMemoryPermissionDataSource`, `InMemoryRoleDataSource`, `InMemoryUserPermissionDataSource`, `InMemoryUserRoleDataSource`, `InMemoryRolePermissionDataSource` | CRUD persistence, isolation between stores, composite-key lookup & delete | PASS |
| REQ-09 | `zuraffa_permissions` / `zuraffa_permissions.dart` | RBAC repositories & `EntityQuery` contract | `EntityQuery`, `PermissionRepository`, `RoleRepository`, `UserPermissionRepository`, `UserRoleRepository`, `RolePermissionRepository` | Query filtering, create/get/list/delete across all 5 repositories | PASS |
| REQ-10 | `zuraffa_permissions` / `zuraffa_permissions.dart` | RBAC use cases, params & `PermissionsModule` | `CreatePermissionUseCase`, `CreateRoleUseCase`, `GrantPermissionToRoleUseCase`, `GrantPermissionToUserUseCase`, `RevokePermissionParams`, `RevokePermissionFromUserUseCase`, `AssignRoleToUserUseCase`, `RemoveRoleParams`, `RemoveRoleFromUserUseCase`, `CheckPermissionParams`, `CheckPermissionUseCase`, `ListUserPermissionsParams`, `ListUserPermissionsUseCase`, `PermissionsModule` | Direct & role-inherited grants, revocation, listing, module start/stop lifecycle | PASS |

### REQ-01: Existing Outcome-Matrix App, Manifest Audit & Built-In Scopes

- **Package & Barrel(s)**: `zuraffa_permissions` — `package:zuraffa_permissions/zuraffa_permissions.dart`
- **Target Example File(s)**: `packages/zuraffa_permissions/example/lib/main.dart`, `packages/zuraffa_permissions/example/test/outcome_matrix_test.dart`, `packages/zuraffa_permissions/example/test/widget_test.dart`
- **Public Surface Covered**: `BuiltInPermissionScopes`, `InMemoryPermissionAdapter`, `PermissionService`, `PermissionScope`, `PermissionStatus`, `PermissionRequestResult`
- **Scenario to Implement**: Run the existing outcome-matrix widget/unit tests covering all 11 built-in scopes (`camera`, `photos`, `notifications`, `locationWhenInUse`, `locationAlways`, `microphone`, `storage`, `biometrics`, `contacts`, `calendar`, `tracking`) across all 6 `PermissionStatus` outcomes, and verify `example/README.md` accurately documents the matrix + RBAC verification test.
- **Assertions Required**:
  - Existing `outcome_matrix_test.dart` and `widget_test.dart` pass under `flutter test --concurrency=2`.
  - Every `BuiltInPermissionScopes` entry is exercised through `check`, `request`, and `openSettings` (on permanently denied).
  - `PermissionRequestResult` accurately preserves scope, status, and wire serialization.
- **Battle-Test Probes (Likely Real Gaps)**:
  - `packages/zuraffa_permissions/example/pubspec.yaml` declares stale `^8.0.0-dev.63` constraints vs `8.0.0-dev.66` and `zuraffa_core: ^8.0.0-dev.45` (must stay aligned via mono-version bump).
  - `example/pubspec.yaml` uses `environment.sdk: ^3.13.1` while packages specify `^3.11.0`.

### REQ-02: Custom Scope Registry & Platform Port Registry Lifecycle

- **Package & Barrel(s)**: `zuraffa_permissions` — `package:zuraffa_permissions/zuraffa_permissions.dart`
- **Target Example File(s)**: `packages/zuraffa_permissions/example/test/example_verification_test.dart`
- **Public Surface Covered**: `PermissionScopeRegistry`, `PermissionPort`, `permissionPlatformPorts`, `registerPlatformPermissionPort`, `resetPlatformPermissionPort`, `clearPlatformPermissionPort`, `defaultPermissionPort`
- **Scenario to Implement**: Register a custom `PermissionScope` inside `PermissionScopeRegistry` (and verify lookup + built-in scopes), register a fake `PermissionPort` with `registerPlatformPermissionPort`, verify `defaultPermissionPort()` returns it, then test `resetPlatformPermissionPort()` and `clearPlatformPermissionPort()` teardown behavior.
- **Assertions Required**:
  - `defaultPermissionPort()` returns the registered port when set, and falls back to `InMemoryPermissionAdapter` after `clearPlatformPermissionPort()`.
  - `resetPlatformPermissionPort()` restores state cleanly between tests without leaking global mutations.
  - Custom scopes registered in `PermissionScopeRegistry` work end to end through `PermissionService`.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Confirm `registerPlatformPermissionPort` does not silently swallow conflicting registrations.
  - Unknown scopes must return `denied` (never throw) when routed through the default/macOS adapters.

### REQ-03: `MethodChannelPermissionAdapter` Offline Verification

- **Package & Barrel(s)**: `zuraffa_permissions` — `package:zuraffa_permissions/zuraffa_permissions.dart`
- **Target Example File(s)**: `packages/zuraffa_permissions/example/test/example_verification_test.dart`
- **Public Surface Covered**: `MethodChannelPermissionAdapter`
- **Scenario to Implement**: Wire `TestDefaultBinaryMessengerBinding` on `MethodChannel('zuraffa_permissions')` to return scripted wire statuses (`granted`, `denied`, `permanentlyDenied`, `restricted`, `limited`, `provisional`, `undetermined`), boolean `openSettings` responses, `MissingPluginException`, and `PlatformException`; call all methods on `MethodChannelPermissionAdapter`.
- **Assertions Required**:
  - Every returned wire status maps to the matching `PermissionStatus`.
  - Unknown status strings and `PlatformException` / `MissingPluginException` convert to safe typed results/failures without uncaught exceptions.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Null return from `invokeMethod` on `check`/`request`/`openSettings` must not cause a `TypeError` cast crash.

### REQ-04: Platform Interface Wire Status & Default Fallback

- **Package & Barrel(s)**: `zuraffa_permissions_platform_interface` — `package:zuraffa_permissions_platform_interface/zuraffa_permissions_platform_interface.dart`
- **Target Example File(s)**: `packages/zuraffa_permissions_platform_interface/example/bin/zuraffa_permissions_platform_interface_example.dart`
- **Public Surface Covered**: `PermissionWireStatus`, `ZuraffaPermissionsPlatform`, `DefaultZuraffaPermissionsPlatform`
- **Scenario to Implement**: Verify every `PermissionWireStatus` value encodes/decodes cleanly, inspect `ZuraffaPermissionsPlatform.instance` defaulting to `DefaultZuraffaPermissionsPlatform`, call `check`, `request`, and `openSettings` on the default implementation, and swap in a fake subclass to verify instance replacement/reset.
- **Assertions Required**:
  - Every `PermissionWireStatus` case maps deterministically without loss.
  - `DefaultZuraffaPermissionsPlatform` returns `undetermined` / `false` safely without touching native plugins.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Verify `zuraffa_permissions_platform_interface` stays 100% pure Dart (zero `package:flutter` imports).

### REQ-05: Platform Interface Conformance Suite

- **Package & Barrel(s)**: `zuraffa_permissions_platform_interface` — `package:zuraffa_permissions_platform_interface/testing.dart`
- **Target Example File(s)**: `packages/zuraffa_permissions_platform_interface/example/bin/zuraffa_permissions_platform_interface_example.dart`
- **Public Surface Covered**: `PermissionPlatformConformanceSubject`
- **Scenario to Implement**: Instantiate `PermissionPlatformConformanceSubject` for both `DefaultZuraffaPermissionsPlatform` and a custom fake `ZuraffaPermissionsPlatform`, running all contract checks exposed by the conformance subject.
- **Assertions Required**:
  - Both subjects pass every conformance assertion with zero failures.
  - Confirm `testing.dart` exports cleanly without pulling app-facing dependencies.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check whether `PermissionPlatformConformanceSubject` accepts async teardown or leaves `ZuraffaPermissionsPlatform.instance` mutated after running.

### REQ-06: Endorsed Android, iOS & macOS Adapters Offline Registration

- **Package & Barrel(s)**: `zuraffa_permissions_android` — `package:zuraffa_permissions_android/zuraffa_permissions_android.dart`; `zuraffa_permissions_ios` — `package:zuraffa_permissions_ios/zuraffa_permissions_ios.dart`; `zuraffa_permissions_macos` — `package:zuraffa_permissions_macos/zuraffa_permissions_macos.dart`
- **Target Example File(s)**: `packages/zuraffa_permissions_android/example/test/example_verification_test.dart`, `packages/zuraffa_permissions_ios/example/test/example_verification_test.dart`, `packages/zuraffa_permissions_macos/example/test/example_verification_test.dart`
- **Public Surface Covered**: `ZuraffaPermissionsAndroid`, `ZuraffaPermissionsIOS`, `ZuraffaPermissionsMacOS`
- **Scenario to Implement**: In each OS adapter's `example/` test, mock `MethodChannel('zuraffa_permissions')` via `TestDefaultBinaryMessengerBinding`, call `registerWith()`, verify both `ZuraffaPermissionsPlatform.instance` and `platformNotificationPorts`/permission port binding, and exercise `check`, `request`, `openSettings` (plus macOS desktop unsupported-scope expectation notes for `camera`/`location`/unknown scopes).
- **Assertions Required**:
  - Each `registerWith()` installs the `MethodChannel`-backed implementation on channel `'zuraffa_permissions'`.
  - Recorded method names and scope arguments match the platform interface contract.
  - Each sibling's `example/pubspec.yaml` declares `publish_to: none` and `path: ../`.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Note `README.md` warning that `default_package` only resolves adapters present in the app's dependency graph — ensure `zuraffa_permissions`'s endorsements match all 3 package names.
  - Verify `registerWith()` can be called repeatedly during tests after `resetPlatformPermissionPort()`.

### REQ-07: Zorphy v3 RBAC Entities, Composite Keys & Companions

- **Package & Barrel(s)**: `zuraffa_permissions` — `package:zuraffa_permissions/zuraffa_permissions.dart`
- **Target Example File(s)**: `packages/zuraffa_permissions/example/test/example_verification_test.dart`
- **Public Surface Covered**: `Permission`, `Role`, `UserPermissionKey`, `UserPermission`, `UserPermissionKeyField`, `UserRoleKey`, `UserRole`, `UserRoleKeyField`, `RolePermissionKey`, `RolePermission`, `RolePermissionKeyField` (plus 40 Zorphy companions rolled up across all 7 parents: `Permission`, `PermissionRequestResult`, `PermissionScope`, `Role`, `RolePermission`, `UserPermission`, `UserRole`)
- **Scenario to Implement**: Construct all 7 Zorphy parent archetypes and all 3 composite keys (`UserPermissionKey`, `UserRoleKey`, `RolePermissionKey`) with their `*KeyField` descriptors; exercise JSON/wire round-trips, `copyWith`, generated `Patch`, `MockData`, `Lenses`/`Fields`, and equality/hashCode semantics.
- **Assertions Required**:
  - Composite keys with matching fields compare equal and produce identical `hashCode`.
  - All 7 Zorphy parent archetypes round-trip through JSON/wire identically.
  - Generated `*KeyField` descriptors reference exact field names matching serialized JSON keys.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Nullable fields on `Permission`/`Role` (e.g. `description`) cleared via `copyWith`/patch must not silently retain stale values.

### REQ-08: In-Memory RBAC Store & Typed Data Sources

- **Package & Barrel(s)**: `zuraffa_permissions` — `package:zuraffa_permissions/zuraffa_permissions.dart`
- **Target Example File(s)**: `packages/zuraffa_permissions/example/test/example_verification_test.dart`
- **Public Surface Covered**: `InMemoryPermissionStore`, `InMemoryStoreOps`, `InMemoryPermissionDataSource`, `InMemoryRoleDataSource`, `InMemoryUserPermissionDataSource`, `InMemoryUserRoleDataSource`, `InMemoryRolePermissionDataSource`
- **Scenario to Implement**: Instantiate two independent `InMemoryPermissionStore` instances, exercise `InMemoryStoreOps` helpers and all 5 typed data sources (`create`, `get`, `getList`, `update`, `delete`), and assert complete isolation between the two store instances.
- **Assertions Required**:
  - Data written to store A is never visible in store B.
  - Composite-key entities (`UserPermission`, `UserRole`, `RolePermission`) insert, fetch, overwrite, and delete accurately.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Missing-entity fetch/delete must behave consistently without crashing with `StateError`.

### REQ-09: RBAC Repositories & `EntityQuery` Contract

- **Package & Barrel(s)**: `zuraffa_permissions` — `package:zuraffa_permissions/zuraffa_permissions.dart`
- **Target Example File(s)**: `packages/zuraffa_permissions/example/test/example_verification_test.dart`
- **Public Surface Covered**: `EntityQuery`, `PermissionRepository`, `RoleRepository`, `UserPermissionRepository`, `UserRoleRepository`, `RolePermissionRepository`
- **Scenario to Implement**: Wrap the 5 in-memory data sources in typed `PermissionRepository`, `RoleRepository`, `UserPermissionRepository`, `UserRoleRepository`, and `RolePermissionRepository` instances; perform create, lookup, filtered list via `EntityQuery`, and delete operations.
- **Assertions Required**:
  - Each repository contract handles `EntityQuery` filtering/sorting deterministically.
  - Cross-entity relations stay consistent after deletes.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check for `EntityQuery` symbol ambiguity when a consumer app imports both `zuraffa_permissions` and `zuraffa_notifications`.

### REQ-10: RBAC Use Cases, Params & `PermissionsModule` Lifecycle

- **Package & Barrel(s)**: `zuraffa_permissions` — `package:zuraffa_permissions/zuraffa_permissions.dart`
- **Target Example File(s)**: `packages/zuraffa_permissions/example/test/example_verification_test.dart`
- **Public Surface Covered**: `CreatePermissionUseCase`, `CreateRoleUseCase`, `GrantPermissionToRoleUseCase`, `GrantPermissionToUserUseCase`, `RevokePermissionParams`, `RevokePermissionFromUserUseCase`, `AssignRoleToUserUseCase`, `RemoveRoleParams`, `RemoveRoleFromUserUseCase`, `CheckPermissionParams`, `CheckPermissionUseCase`, `ListUserPermissionsParams`, `ListUserPermissionsUseCase`, `PermissionsModule`
- **Scenario to Implement**: Wire an end-to-end RBAC scenario: create permissions and roles, grant permission to role, assign role to user, grant direct permission to user, verify `CheckPermissionUseCase` and `ListUserPermissionsUseCase` reflect both direct and role-inherited grants, revoke direct permission, remove role, re-verify access denied; also start and stop `PermissionsModule`.
- **Assertions Required**:
  - `CheckPermissionUseCase` returns granted for direct and role-inherited permissions, and denied once revoked/removed.
  - `ListUserPermissionsUseCase` deduplicates permissions granted both directly and via role.
  - `PermissionsModule` starts and stops cleanly with zero global locator dependency.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Revoking a direct permission while the user still holds the same permission through a role must leave effective access **granted** until the role is removed.
  - All params objects (`RevokePermissionParams`, `RemoveRoleParams`, `CheckPermissionParams`, `ListUserPermissionsParams`) must reject/handle empty user or permission IDs cleanly.

## 5. Public API Coverage Accounting

| Package | Barrel | Total Symbols | Primary Symbols | Zorphy Companions (Parents) | Covered by REQs | Unaccounted |
| ------- | ------ | ------------- | --------------- | --------------------------- | --------------- | ----------- |
| `zuraffa_permissions` | `zuraffa_permissions.dart` | `92` | `52` | `40` (`7`: `Permission`, `PermissionRequestResult`, `PermissionScope`, `Role`, `RolePermission`, `UserPermission`, `UserRole`) | `REQ-01..REQ-03`, `REQ-07..REQ-10` | `0` |
| `zuraffa_permissions_platform_interface` | `zuraffa_permissions_platform_interface.dart` | `3` | `3` | `0` (`0`) | `REQ-04` | `0` |
| `zuraffa_permissions_platform_interface` | `testing.dart` | `1` | `1` | `0` (`0`) | `REQ-05` | `0` |
| `zuraffa_permissions_android` | `zuraffa_permissions_android.dart` | `1` | `1` | `0` (`0`) | `REQ-06` | `0` |
| `zuraffa_permissions_ios` | `zuraffa_permissions_ios.dart` | `1` | `1` | `0` (`0`) | `REQ-06` | `0` |
| `zuraffa_permissions_macos` | `zuraffa_permissions_macos.dart` | `1` | `1` | `0` (`0`) | `REQ-06` | `0` |

## 6. Gap & Workaround Log

Appended in real time by `package-example-build` whenever a real package or ecosystem misfire is discovered and filed via `/oracle-create-issue`.

| Req ID | Owning Repo | Misfire Summary | Issue (`/oracle-create-issue`) | Workaround / Status |
| ------ | ----------- | --------------- | ------------------------------ | ------------------- |
| REQ-10 | `arrrrny/zuraffa_permissions` | `PermissionsModule` exposes `permissionScopes`, `createPermissionScope`, `getPermissionScope`, and `getPermissionScopeList` whose return types (`PermissionScopeRepository`, `CreatePermissionScopeUseCase`, `GetPermissionScopeUseCase`, `GetPermissionScopeListUseCase`) are marked `(non-public)` in `api.txt` and not exported from `lib/zuraffa_permissions.dart`. | https://github.com/arrrrny/zuraffa_permissions/issues/54 | Non-blocking gap; `REQ-10` verifies all exported RBAC use cases & `PermissionsModule` lifecycle. |
