This page is your map of the `zuraffa_permissions` monorepo: what it is, the single idea that holds it together, and the order in which to read the rest of the wiki. It is written for developers who are new to the project, so it favors a mental model over exhaustive detail. By the end you should understand why the package can run a full permission flow with **no platform at all**, and where each piece of the five-package fleet fits. Every deeper topic is deferred to a dedicated page linked at the bottom.

## The problem it solves

Every Flutter app that touches the camera, photos, notifications, or location eventually needs the same three operations: *check* a permission's current status, *request* it (which may show an OS dialog), and *open* the system settings page so the user can change their mind later. Doing this by hand means talking to a different native API on every platform and juggling a different result shape each time. This project collapses that variety into **one typed contract** — a small abstract class called `PermissionPort` — and pushes all the platform-specific behavior behind it into swappable adapters. The app programs against the port; the port never mentions Kotlin, Swift, or a `MethodChannel`. Sources: [permission_port.dart](packages/zuraffa_permissions/lib/src/domain/permission/permission_port.dart#L4-L24), [zuraffa_permissions.dart](packages/zuraffa_permissions/lib/zuraffa_permissions.dart#L1-L10)

The contract is deliberately tiny. `check(scope)` returns a typed `PermissionStatus`, `request(scope)` returns a `PermissionRequestResult` (the scope, its resolved status, and a timestamp), and `openSettings()` returns a boolean for whether settings could be launched. That is the entire surface a consumer sees. Sources: [permission_port.dart](packages/zuraffa_permissions/lib/src/domain/permission/permission_port.dart#L10-L24), [permission_request_result.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission_request_result/permission_request_result.dart#L10-L16)

## The one idea: a port with a pure-Dart default

The architectural pattern here is **ports and adapters** (hexagonal architecture). The *port* is `PermissionPort`; the *adapters* are the platform packages. The clever part is the default: when no platform package is present, the app package ships an `InMemoryPermissionAdapter` — a pure-Dart state machine that starts every scope at `undetermined` and lets tests *grant*, *deny*, or *permanentlyDeny* any scope on demand. Because the default is pure Dart, your entire permission logic (and the package's own test suite) runs without a phone, a simulator, or any native code. Sources: [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L5-L45), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L99-L118)

A platform package flips the default from in-memory to real. Each adapter's `registerWith()` — which Flutter calls automatically at app startup — installs a factory that returns a `MethodChannelPermissionAdapter`, so any app that depends on the adapter gets real OS permissions without wiring anything by hand. The Android, iOS, and macOS entrypoints are identical in shape, which is what keeps the fleet uniform. Sources: [zuraffa_permissions_android.dart](packages/zuraffa_permissions_android/lib/zuraffa_permissions_android.dart#L4-L13), [zuraffa_permissions_macos.dart](packages/zuraffa_permissions_macos/lib/zuraffa_permissions_macos.dart#L4-L13), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L107-L118)

The diagram below ties the layers together. Read it as a request traveling from your app, down through the typed port, and out to whichever adapter is installed — with the pure-Dart default as the always-available fallback. Before the diagram, note the three tiers: the **app package** (typed port, service, entities), the **platform interface** (the wire contract and its MethodChannel bridge), and the **native adapters** (Android/iOS/macOS).

```mermaid
flowchart TD
    App["Your App / Feature code"] --> Service["PermissionService<br/>(scope registry + guard)"]
    Service --> Port["PermissionPort<br/>(check / request / openSettings)"]
    Port -->|no platform registered| Mem["InMemoryPermissionAdapter<br/>(pure-Dart default)"]
    Port -->|platform registered| Bridge["MethodChannelPermissionAdapter<br/>(wire → typed)"]
    Bridge --> Platform["ZuraffaPermissionsPlatform<br/>(MethodChannel 'zuraffa_permissions')"]
    Platform --> Android["Android adapter<br/>(ActivityCompat)"]
    Platform --> iOS["iOS adapter<br/>(AVFoundation, Photos…)"]
    Platform --> MacOS["macOS adapter<br/>(AppKit, Notifications…)"]
```

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L66-L97), [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L19-L45), [permission_platform_interface.dart](packages/zuraffa_permissions_platform_interface/lib/src/permission_platform_interface.dart#L24-L54)

## The five-package fleet

The repository is a **monorepo of five federated Flutter packages** that all share one version. The app package is the only one you add first; the platform interface arrives transitively, and you add each native adapter you actually target. The table summarizes who does what. Sources: [README.md](README.md#L21-L49), [zuraffa_permissions/pubspec.yaml](packages/zuraffa_permissions/pubspec.yaml#L1-L12)

| Package | Role | Backing APIs / Notes |
| --- | --- | --- |
| `zuraffa_permissions` | App-facing: `PermissionPort`, `PermissionService`, RBAC entities + use cases, in-memory default | Pure Dart; the base dependency |
| `zuraffa_permissions_platform_interface` | The wire contract + `MethodChannel` bridge | Defines `ZuraffaPermissionsPlatform` and status strings |
| `zuraffa_permissions_android` | Android adapter | `ActivityCompat` runtime prompts |
| `zuraffa_permissions_ios` | iOS adapter | AVFoundation, Photos, Notifications, CoreLocation |
| `zuraffa_permissions_macos` | macOS adapter | AppKit, Notifications, Photos, LocalAuthentication |

Sources: [README.md](README.md#L21-L58), [zuraffa_permissions_android.dart](packages/zuraffa_permissions_android/lib/zuraffa_permissions_android.dart#L4-L13)

## What a request looks like at a glance

The status vocabulary is small and fixed: `granted`, `denied`, `permanentlyDenied`, `undetermined`, `restricted`, and `limited`. The one rule worth internalizing early is that requesting a **permanently-denied** scope never re-prompts — the OS would not show a dialog anyway — so `request` simply reports the status and lets *you* decide whether to send the user to settings. This "silent, report-don't-prompt" behavior is consistent across the in-memory default and the real adapters. Sources: [permission_status.dart](packages/zuraffa_permissions/lib/src/domain/entities/enums/permission_status.dart#L4-L11), [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L51-L76)

Eleven scopes ship with zero configuration — camera, photos, notifications, locationWhenInUse, locationAlways, microphone, storage, biometrics, contacts, calendar, and tracking — and the `PermissionScopeRegistry` holds them plus any custom scopes you register, rejecting duplicate ids so one feature cannot silently shadow another. The `PermissionService` wraps the port with this registry and fails fast on an unknown scope id (a typo in your own wiring should error, not "succeed"). Sources: [built_in_permission_scopes.dart](packages/zuraffa_permissions/lib/src/domain/entities/scopes/built_in_permission_scopes.dart#L5-L107), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L20-L97)

Beyond the OS-permission port, the app package also carries a lightweight **RBAC layer** (roles, user-role and role-permission links, and access-control use cases such as `CheckPermissionUseCase`) built on the Zuraffa framework, with entities generated by the Zorphy CLI. You do not need it to request a camera permission, but it is part of the same package and shares the same dependency-injection seam. Sources: [check_permission_usecase.dart](packages/zuraffa_permissions/lib/src/domain/usecases/access_control/check_permission_usecase.dart#L21-L69), [permission_scope.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission_scope/permission_scope.dart#L1-L16)

## Repository shape

The tree below shows the top of the monorepo so the package boundaries are concrete. The `packages/` directory holds the five members; `specs/` holds the spec-driven development records; and `scripts/` plus `.github/workflows/` hold the local and CI verification tooling. Sources: [README.md](README.md#L100-L113)

```
zuraffa_permissions/
├── packages/
│   ├── zuraffa_permissions/                 # app-facing port + service + RBAC
│   ├── zuraffa_permissions_platform_interface/  # wire contract + MethodChannel
│   ├── zuraffa_permissions_android/         # Android adapter
│   ├── zuraffa_permissions_ios/             # iOS adapter
│   └── zuraffa_permissions_macos/           # macOS adapter
├── specs/                                   # spec-driven development records
├── scripts/                                 # local verification + publish helpers
└── .github/workflows/test.yml               # CI: analyze, test, dry-run publish
```

Sources: [README.md](README.md#L14-L32), [README.md](README.md#L100-L113)

## Where to go next

Follow this progression to build understanding in order. Start by installing and running a single request, then widen out to the everyday flows, the package responsibilities, and finally the architecture and native adapters.

1. [Quick Start: Install, Request a Permission, Open Settings](2-quick-start-install-request-a-permission-open-settings) — get a first request running end to end.
2. [Checking and Requesting a Scope: the Full Outcome Flow](3-checking-and-requesting-a-scope-the-full-outcome-flow) — the complete status lifecycle.
3. [The Eleven Built-in Scopes and Registering Custom Ones](4-the-eleven-built-in-scopes-and-registering-custom-ones) — scope metadata and the registry.
4. [Selecting and Wiring a Platform Adapter in an App](5-selecting-and-wiring-a-platform-adapter-in-an-app) — choosing Android/iOS/macOS.
5. [Monorepo Layout: Five Packages and Their Responsibilities](7-monorepo-layout-five-packages-and-their-responsibilities) — how the fleet fits together.
6. [Ports and Adapters: Why the Contract Is Technology-Agnostic](11-ports-and-adapters-why-the-contract-is-technology-agnostic) — the core architectural rationale.