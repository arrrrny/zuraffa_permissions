The app-facing `zuraffa_permissions` package is deliberately **pure Dart**: it ships a technology-agnostic `PermissionPort` contract and an in-memory default, but no OS integration of its own. Real permissions come from a *platform adapter* — a federated sibling package (`_android`, `_ios`, `_macos`) that implements the port over a MethodChannel. This page explains how an app **selects** which adapter sits behind the port and the three supported ways to **wire** it in, from zero-configuration auto-registration to explicit dependency injection. By the end you will know which adapter your app is actually talking to and how to override it deterministically.

Sources: [zuraffa_permissions.dart](packages/zuraffa_permissions/lib/zuraffa_permissions.dart#L1-L26), [permission_port.dart](packages/zuraffa_permissions/lib/src/domain/permission/permission_port.dart#L4-L24)

## The Selection Rule: One Port, Three Sources
Every `PermissionService` holds exactly one `PermissionPort`. When you construct a service without passing a port, the package resolves a default through a single precedence chain: an **explicitly injected port** wins first, then a **platform factory** installed by a federated package, and finally the **in-memory adapter** as a pure-Dart fallback. This is the entire selection logic — a three-line function — and it is the reason the same app code runs unchanged in tests (in-memory), on a device (native), and in a host that never loaded a platform package (still in-memory).

```mermaid
flowchart TD
    A["new PermissionService()"] --> B{"port injected?"}
    B -- "yes" --> C["Use injected port<br/>(test double or custom)"]
    B -- "no" --> D{"platform factory<br/>registered?"}
    D -- "yes" --> E["Use platform adapter<br/>(MethodChannelPermissionAdapter)"]
    D -- "no" --> F["Use InMemoryPermissionAdapter<br/>(pure-Dart default)"]
    C --> G["PermissionService.port"]
    E --> G
    F --> G
```

The factory slot is a single module-level variable that starts `null`. A federated package fills it at startup; until one does, `_defaultPermissionPort()` returns the in-memory adapter, which is why the package tests without a platform and why consumers can always inject their own port.

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L66-L118)

## How a Federated Adapter Registers Itself
The bridge from "app depends on a platform package" to "the port is now native" is the `registerWith()` method that Flutter calls automatically for any package declaring a `dartPluginClass`. Each platform package's entrypoint does two things: it installs the native MethodChannel implementation as the shared platform-interface instance, and it installs a **port factory** that produces the `MethodChannelPermissionAdapter` bridging that native channel onto the pure-Dart port.

```mermaid
sequenceDiagram
    participant App
    participant Flutter
    participant PlatformPkg as "zuraffa_permissions_android"
    participant Factory as "_platformPortFactory"
    participant Service as "PermissionService"
    Flutter->>PlatformPkg: registerWith() at startup
    PlatformPkg->>PlatformPkg: ZuraffaPermissionsPlatform.instance = MethodChannel...
    PlatformPkg->>Factory: setPlatformPermissionPortFactory(MethodChannelPermissionAdapter())
    App->>Service: new PermissionService() (no port)
    Service->>Factory: _platformPortFactory.call()
    Factory-->>Service: MethodChannelPermissionAdapter
    Service-->>App: port routes to native plugin
```

The three platform entrypoints are byte-for-byte identical apart from the class name, which is the visual signature of a correct federated port: the *selection* is uniform, only the native `pluginClass` behind the channel differs per OS.

| Package | Entrypoint class | Native `pluginClass` | `dartPluginClass` |
|---|---|---|---|
| `zuraffa_permissions_android` | `ZuraffaPermissionsAndroid` | `ZuraffaPermissionsPlugin` (Kotlin) | `ZuraffaPermissionsAndroid` |
| `zuraffa_permissions_ios` | `ZuraffaPermissionsIOS` | `ZuraffaPermissionsPlugin` (Swift) | `ZuraffaPermissionsIOS` |
| `zuraffa_permissions_macos` | `ZuraffaPermissionsMacOS` | `ZuraffaPermissionsPlugin` (Swift) | `ZuraffaPermissionsMacOS` |

Sources: [zuraffa_permissions_android.dart](packages/zuraffa_permissions_android/lib/zuraffa_permissions_android.dart#L8-L13), [zuraffa_permissions_ios.dart](packages/zuraffa_permissions_ios/lib/zuraffa_permissions_ios.dart#L8-L13), [zuraffa_permissions_macos.dart](packages/zuraffa_permissions_macos/lib/zuraffa_permissions_macos.dart#L8-L13), [zuraffa_permissions_android/pubspec.yaml](packages/zuraffa_permissions_android/pubspec.yaml#L12-L19)

## Wiring Option 1 — Zero-Configuration Auto-Registration
The default and recommended path: add the platform package(s) to your app's `pubspec.yaml` and let Flutter register them. Because each federated package declares `implements: zuraffa_permissions` and a `dartPluginClass`, Flutter invokes `registerWith()` during startup, the port factory is filled, and a bare `PermissionService()` transparently uses the native adapter. No Dart wiring code is required in your `main()`.

```dart
// pubspec.yaml (app)
dependencies:
  zuraffa_permissions: ^7.6.1
  zuraffa_permissions_android: ^7.6.1   // registerWith() runs automatically
  zuraffa_permissions_ios: ^7.6.1
  zuraffa_permissions_macos: ^7.6.1

// lib/main.dart — nothing extra needed
final permissions = PermissionService();          // port == MethodChannelPermissionAdapter
final result = await permissions.request('camera');
```

This is exactly what the outcome-matrix example relies on for its **live** tab: `main()` calls `registerPermissionDependencies(GetIt.instance)` with no explicit port, so the registered `PermissionService` resolves whatever factory the platform package installed.

Sources: [example/lib/main.dart](packages/zuraffa_permissions/example/lib/main.dart#L7-L21), [example/pubspec.yaml](packages/zuraffa_permissions/example/pubspec.yaml#L38-L43)

## Wiring Option 2 — Explicit Port Injection
When you want to bypass auto-registration — a widget test, a preview, or a custom adapter — pass the port directly. Injecting a port short-circuits the factory entirely, so this is the deterministic override. The example's **simulator** tab does exactly this, driving a fresh `InMemoryPermissionAdapter` so every scope × status combination can be forced regardless of the host OS.

```dart
// Force the in-memory simulator (tests, previews)
final sim = PermissionService(port: InMemoryPermissionAdapter()..grant('camera'));

// Or route explicitly through the native channel yourself
import 'package:zuraffa_permissions_platform_interface/zuraffa_permissions_platform_interface.dart';
final live = PermissionService(port: MethodChannelPermissionAdapter());
```

| Aspect | Option 1: Auto | Option 2: Inject |
|---|---|---|
| Dart code in `main()` | None | Pass `port:` |
| Adapter chosen by | Flutter `registerWith()` | You, explicitly |
| Best for | Production apps | Tests, previews, custom ports |
| Overrides the factory? | No (uses it) | Yes (skips it) |

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L73-L90), [example/lib/main.dart](packages/zuraffa_permissions/example/lib/main.dart#L23-L47), [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L15-L44)

## Wiring Option 3 — Register the Stack on GetIt
For apps that resolve dependencies from a service locator, `registerPermissionDependencies` wires the port, the scope registry, and the `PermissionService` onto `GetIt` in one call — reusing the same precedence chain (explicit `port:` first, otherwise the platform factory, otherwise in-memory). This is the seam the example uses in `main()`, and it additionally registers the permission-scope repository and RBAC use cases so the whole stack is resolvable from the locator.

```dart
final getIt = GetIt.instance;
registerPermissionDependencies(getIt);                 // port from platform factory
final permissions = getIt<PermissionService>();

// Or pin a specific adapter for a test/preview:
registerPermissionDependencies(getIt, port: InMemoryPermissionAdapter());
```

```mermaid
flowchart LR
    A["registerPermissionDependencies(getIt)"] --> B["registerLazySingleton PermissionPort"]
    A --> C["registerLazySingleton PermissionScopeRegistry"]
    A --> D["registerLazySingleton PermissionService"]
    A --> E["setupDependencies(getIt)<br/>datasources + repos + use cases"]
    B --> F["port ?? _defaultPermissionPort()"]
    F --> G["platform factory<br/>or InMemory fallback"]
```

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L120-L152), [di/index.dart](packages/zuraffa_permissions/lib/src/di/index.dart#L12-L18)

## Verifying Which Adapter Is Live
Because selection is implicit under Option 1, confirm the live adapter rather than assuming it. The port's runtime type is the ground truth: a native app resolves `MethodChannelPermissionAdapter`, while a pure-Dart or pre-registration context resolves `InMemoryPermissionAdapter`. If you see the in-memory type on a device, the platform package is missing from `pubspec.yaml` or its `registerWith()` did not run.

| Observation | Meaning | Fix |
|---|---|---|
| `port is MethodChannelPermissionAdapter` | Native stack wired correctly | None |
| `port is InMemoryPermissionAdapter` on device | No platform package registered | Add `_android`/`_ios`/`_macos` dep |
| `request()` throws `unknown_scope` | Scope not in registry (not an adapter issue) | Register the custom scope |
| Every status `undetermined`, `openSettings()` → `false` | Default platform interface, no native impl | Confirm platform package + `dartPluginClass` |

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L99-L118), [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L19-L44), [permission_platform_interface.dart](packages/zuraffa_permissions_platform_interface/lib/src/permission_platform_interface.dart#L56-L73)

## Where to Go Next
You now understand how an app selects and wires its adapter. To see the wire protocol those adapters speak, continue to [The Wire Protocol: Platform Interface, MethodChannel, and Status Bridging](13-the-wire-protocol-platform-interface-methodchannel-and-status-bridging). For the full registration lifecycle from `registerWith()` to the default port, read [Federated Registration: From registerWith() to the Default Port](12-federated-registration-from-registerwith-to-the-default-port). To run the app that demonstrates both the live and simulator adapters side by side, see [Running the Outcome-Matrix Example App](6-running-the-outcome-matrix-example-app), and for the broader DI wiring behind `registerPermissionDependencies`, see [Dependency Injection: GetIt, Generated Service Locator, and Use-Case Wiring](14-dependency-injection-getit-generated-service-locator-and-use-case-wiring).