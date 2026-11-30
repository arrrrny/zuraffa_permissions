This page is the map of the repository. It answers one question a newcomer usually asks first: *when I need to change something, which directory do I open?* By the end you will know what the five packages under `packages/` each own, which direction their dependencies point, what the non-package directories at the repository root are for, and why all five always carry the same version number. Deeper treatment of the contract itself lives in [Ports and Adapters: Why the Contract Is Technology-Agnostic](11-ports-and-adapters-why-the-contract-is-technology-agnostic), and the registration mechanics in [Federated Registration: From registerWith() to the Default Port](12-federated-registration-from-registerwith-to-the-default-port).

Sources: [README.md](README.md#L21-L32), [zuraffa_permissions.dart](packages/zuraffa_permissions/lib/zuraffa_permissions.dart#L1-L10)

## What Kind of Monorepo This Is

A monorepo is simply one repository holding several publishable packages. This one holds **five**, and they are *federated* — each is an independent Flutter/Dart package with its own `pubspec.yaml` that resolves its own dependencies, rather than one workspace manifest tying them together. There is no root `pubspec.yaml` and no `melos.yaml` at the top level; the repository root contains only documentation, tooling, and the `packages/` directory. Each member therefore has its own `pubspec.lock` from local resolution.

The five members share **one version number**, currently `7.6.1`, and every in-family constraint is written as `^7.6.1`. That single rule is what makes the layout feel like one product instead of five unrelated packages, and it is enforced mechanically rather than by convention.

Sources: [README.md](README.md#L90-L98), [check_fleet_versions.sh](scripts/check_fleet_versions.sh#L20-L32)

## The Repository at a Glance

The tree below is the whole repository, with the package internals collapsed to the directories that matter. Read `packages/` as the product, and everything else as the scaffolding that keeps the product honest.

```
zuraffa_permissions/
├── packages/
│   ├── zuraffa_permissions/                  # app-facing: port, service, RBAC
│   │   ├── lib/                              #   pure Dart, no Flutter SDK dep
│   │   ├── test/                             #   3 suites
│   │   └── example/                          #   the runnable outcome-matrix app
│   ├── zuraffa_permissions_platform_interface/
│   │   ├── lib/src/                          #   wire contract + MethodChannel bridge
│   │   ├── test/                             #   1 behavioural suite
│   │   ├── specs/                            #   package-local spec + TDD records
│   │   └── example/                          #   README stub only
│   ├── zuraffa_permissions_android/
│   │   ├── lib/                              #   Dart entrypoint (registerWith)
│   │   ├── android/…/ZuraffaPermissionsPlugin.kt
│   │   └── example/                          #   README stub only
│   ├── zuraffa_permissions_ios/
│   │   ├── lib/  ios/…/SwiftZuraffaPermissionsPlugin.swift
│   │   └── test/                             #   SPM manifest contract
│   └── zuraffa_permissions_macos/
│       ├── lib/  macos/…/SwiftZuraffaPermissionsPlugin.swift
│       └── test/                             #   SPM contract + notification parity
├── example/                                  # platform shells only, no runnable app
├── scripts/                                  # local CI, fleet parity, publish helpers
├── specs/                                    # spec-driven development records
├── .github/workflows/test.yml                # the CI gate
├── AGENTS.md  CHANGELOG.md  PUBLISH.md  README.md
```

Two details in that tree surprise most newcomers. First, only `zuraffa_permissions` contains a real example app; the `example/` folders inside the other four packages are single-README stubs, which is why CI treats them as documentation rather than build targets. Second, the top-level `example/` directory is *not* an app — it holds only Android/iOS/macOS platform shells, and the README says so explicitly to prevent someone from trying to run it.

Sources: [README.md](README.md#L100-L113), [PUBLISH.md](PUBLISH.md#L31-L34)

## Dependency Direction: One Arrow, No Cycles

The most important thing to internalize about this layout is that dependencies flow in **one direction only**. The app package depends on nothing in the family. The platform interface depends on the app package. Each native adapter depends on both. Nothing depends back upward, so there are no cycles and no surprises about which package can see which types.

```mermaid
flowchart TD
    Core["zuraffa_permissions<br/>(pure Dart)"]
    PF["zuraffa_permissions_platform_interface<br/>(Flutter + plugin_platform_interface)"]
    A["zuraffa_permissions_android"]
    I["zuraffa_permissions_ios"]
    M["zuraffa_permissions_macos"]
    PF --> Core
    A --> Core
    A --> PF
    I --> Core
    I --> PF
    M --> Core
    M --> PF
```

The practical consequence: the typed vocabulary (`PermissionStatus`, `PermissionRequestResult`, `PermissionPort`) is defined once, in the app package, and every other member imports it from there. The adapters never define their own status types — they define *strings* that the bridge converts.

Sources: [zuraffa_permissions/pubspec.yaml](packages/zuraffa_permissions/pubspec.yaml#L9-L12), [zuraffa_permissions_platform_interface/pubspec.yaml](packages/zuraffa_permissions_platform_interface/pubspec.yaml#L13-L17), [zuraffa_permissions_android/pubspec.yaml](packages/zuraffa_permissions_android/pubspec.yaml#L21-L25)

## The Five Packages and What Each Owns

| Package | Toolchain | Depends on (in-family) | Owns | Native code |
| --- | --- | --- | --- | --- |
| `zuraffa_permissions` | `dart` | — (only `zuraffa`) | `PermissionPort`, `PermissionService`, `PermissionScopeRegistry`, eleven built-in scopes, `InMemoryPermissionAdapter`, RBAC entities/repositories/use cases, DI wiring | none |
| `zuraffa_permissions_platform_interface` | `flutter` | app package | `ZuraffaPermissionsPlatform`, `PermissionWireStatus`, `MethodChannelZuraffaPermissions`, `MethodChannelPermissionAdapter` | none |
| `zuraffa_permissions_android` | `flutter` | app package, platform interface | Dart `registerWith()` entrypoint | Kotlin, `ActivityCompat` |
| `zuraffa_permissions_ios` | `flutter` | app package, platform interface | Dart `registerWith()` entrypoint | Swift, AVFoundation/Photos/CoreLocation/etc. |
| `zuraffa_permissions_macos` | `flutter` | app package, platform interface | Dart `registerWith()` entrypoint | Swift, AppKit/UserNotifications/etc. |

The toolchain column is not cosmetic: CI picks `dart` for the first member and `flutter` for the other four, and the app package's `analysis_options.yaml` deliberately *excludes* the four sibling directories because they are analyzed by their own Flutter toolchains.

Sources: [test.yml](.github/workflows/test.yml#L48-L59), [analysis_options.yaml](packages/zuraffa_permissions/analysis_options.yaml#L1-L16)

### 1. `zuraffa_permissions` — the app-facing package

This is the only package an application must add, and the only one that is **pure Dart** (its `pubspec.yaml` declares an `sdk` constraint but no Flutter SDK dependency). Its barrel file exports exactly the surface a consumer needs: the port, the in-memory default adapter, the status enum, the request-result entity, the scope entity, the eleven built-in scopes, the RBAC entities and repositories, the use cases, the in-memory store, and the service. If it is not in that export list, it is internal.

Inside `lib/src/` the folder names are the architecture: `domain/` (entities, the port, repository contracts, use cases), `data/` (datasources, repositories, the in-memory adapter), and `di/` (generated GetIt registration). The service layer is small and readable — `PermissionScopeRegistry` holds the built-ins plus customs and rejects duplicate ids, `PermissionService` guards against unknown scope ids, and a module-level factory slot lets a platform package replace the in-memory default.

Sources: [zuraffa_permissions.dart](packages/zuraffa_permissions/lib/zuraffa_permissions.dart#L28-L54), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L20-L118), [di/index.dart](packages/zuraffa_permissions/lib/src/di/index.dart#L12-L16)

### 2. `zuraffa_permissions_platform_interface` — the wire contract

This package owns the *string* vocabulary and the channel. `PermissionWireStatus` fixes six status strings; `ZuraffaPermissionsPlatform` is the token-verified platform interface with three methods (`checkPermissions`, `requestPermissions`, `openSettings`) plus a `DefaultZuraffaPermissionsPlatform` fallback that reports everything as `undetermined`; `MethodChannelZuraffaPermissions` is the client half that invokes the single shared channel name `zuraffa_permissions`; and `MethodChannelPermissionAdapter` converts wire strings into the typed enum, degrading unknown values to `undetermined` so a newer native SDK can never crash an older app.

Its README is explicit that consumers should never depend on it directly — it arrives transitively. It is also the only member with its own `specs/` directory, holding the `001-method-channel-port` spec and its TDD evidence.

Sources: [permission_platform_interface.dart](packages/zuraffa_permissions_platform_interface/lib/src/permission_platform_interface.dart#L5-L73), [method_channel_zuraffa_permissions.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_zuraffa_permissions.dart#L9-L41), [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L19-L61)

### 3–5. The three native adapters

The three adapter packages are intentionally near-identical in shape, which is what makes the fleet uniform. Each declares `flutter.plugin.implements: zuraffa_permissions` with one platform block naming a native `pluginClass` and a `dartPluginClass`, and each ships a Dart entrypoint whose `registerWith()` does exactly two things: install the MethodChannel implementation as the shared platform instance, and install a port factory returning `MethodChannelPermissionAdapter`.

| Adapter | Dart entrypoint | Native file | Platform block |
| --- | --- | --- | --- |
| Android | `ZuraffaPermissionsAndroid` | `android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt` (397 lines) | `package: com.zuraffa.permissions` |
| iOS | `ZuraffaPermissionsIOS` | `ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift` (402 lines) | `pluginClass: ZuraffaPermissionsPlugin` |
| macOS | `ZuraffaPermissionsMacOS` | `macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift` (335 lines) | `pluginClass: ZuraffaPermissionsPlugin` |

All three native plugins speak the same three-method protocol and mirror the same six wire statuses as string constants. They differ only in *how* they resolve a scope: Android maps scope ids to `Manifest.permission` lists and uses `shouldShowRequestPermissionRationale` to distinguish `denied` from `permanentlyDenied`; iOS switches over AVFoundation, Photos, CoreLocation, Contacts, EventKit, LocalAuthentication and uses a request-count heuristic for permanent denial; macOS shares the iOS framework surfaces but treats camera and location as unsupported, reporting `denied` without ever prompting.

Sources: [zuraffa_permissions_android.dart](packages/zuraffa_permissions_android/lib/zuraffa_permissions_android.dart#L4-L13), [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L22-L52), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L10-L40)

## Which Directory Do I Open?

Use this table as the routing rule. It is the fastest way to go from a task description to a working directory.

| If the task is about… | Open | Do not open |
| --- | --- | --- |
| The `PermissionPort` contract, statuses, scopes, RBAC, DI | `packages/zuraffa_permissions/lib/src/` | any adapter |
| The channel name, wire strings, the bridge | `packages/zuraffa_permissions_platform_interface/lib/src/` | the app package |
| An Android prompt or manifest mapping | `packages/zuraffa_permissions_android/android/` | Dart `lib/` (it is 13 lines) |
| An iOS/macOS framework call | `packages/zuraffa_permissions_{ios,macos}/{ios,macos}/` | the app package |
| The demonstrator app | `packages/zuraffa_permissions/example/` | top-level `example/` |
| Release or version questions | `scripts/` + `PUBLISH.md` | package sources |

The example app is worth one extra note because it is the only runnable thing in the repository. It lives *inside* the app package, depends on all five members at `^7.6.1`, and its `test/` directory holds the headless suites that CI runs while `integration_test/` is excluded because it needs a real device. Its purpose and controls are covered in [Running the Outcome-Matrix Example App](6-running-the-outcome-matrix-example-app).

Sources: [example/pubspec.yaml](packages/zuraffa_permissions/example/pubspec.yaml#L36-L58), [example/README.md](packages/zuraffa_permissions/example/README.md#L1-L14), [test.yml](.github/workflows/test.yml#L110-L136)

## One Version, Five Pubspecs

Every member's `pubspec.yaml` reads `version: 7.6.1`, every in-family constraint reads `^7.6.1`, and the README install snippet shows the same number. That is not maintained by hand — `scripts/check_fleet_versions.sh` fails the build, naming the offending member, if any member's version drifts, if any in-family constraint stops reading `^<fleet version>`, or if the README install guide falls behind.

```mermaid
flowchart LR
    Bump["fleet mono bump<br/>update_fleet.sh &lt;version&gt;"] --> V["all five pubspecs<br/>version: X"]
    Bump --> C["in-family constraints<br/>^X"]
    Bump --> R["README install guide<br/>^X"]
    V --> Check["check_fleet_versions.sh"]
    C --> Check
    R --> Check
    Check --> CI["CI job: fleet parity"]
```

Because releases move versions only through the fleet mono bump, and packages are published in a fixed order (app package first, then the platform interface, then the three adapters), the layout and the release process are two views of the same structure. The full publish sequence is documented in [Release Pipeline: Preparation, Publish Order, and Post-Publish Steps](26-release-pipeline-preparation-publish-order-and-post-publish-steps), and the parity machinery in [Mono Versioning and Fleet Parity Enforcement](25-mono-versioning-and-fleet-parity-enforcement).

Sources: [check_fleet_versions.sh](scripts/check_fleet_versions.sh#L1-L48), [PUBLISH.md](PUBLISH.md#L5-L13), [README.md](README.md#L90-L98)

## What to Read Next

You now have the map. Pick a destination based on what you want to do:

- **Use the library in an app** → [Quick Start: Install, Request a Permission, Open Settings](2-quick-start-install-request-a-permission-open-settings), then [Selecting and Wiring a Platform Adapter in an App](5-selecting-and-wiring-a-platform-adapter-in-an-app).
- **Understand why the layout looks like this** → [Ports and Adapters: Why the Contract Is Technology-Agnostic](11-ports-and-adapters-why-the-contract-is-technology-agnostic), then [Federated Registration: From registerWith() to the Default Port](12-federated-registration-from-registerwith-to-the-default-port).
- **Follow a request across the boundary** → [The Wire Protocol: Platform Interface, MethodChannel, and Status Bridging](13-the-wire-protocol-platform-interface-methodchannel-and-status-bridging).
- **Change code and prove it still works** → [Verifying Changes Locally Without GitHub Actions](8-verifying-changes-locally-without-github-actions) and [Test Strategy: In-Memory Doubles, Widget Tests, and Device Integration Tests](23-test-strategy-in-memory-doubles-widget-tests-and-device-integration-tests).
- **Understand the records that document decisions** → [Spec-Driven Development: Specs, Tasks, and TDD Records](9-spec-driven-development-specs-tasks-and-tdd-records).