Federated registration is the mechanism that turns a deliberately pure-Dart permission package into an OS-backed plugin without changing application code. The architecture separates two registrations that are easy to conflate: a **wire-level platform registration**, which selects the object that speaks the native `MethodChannel`, and an **app-facing port-factory registration**, which selects the `PermissionPort` used by `PermissionService` and dependency injection. Flutter invokes each platform package’s `dartPluginClass.registerWith()` during plugin startup; later, the application resolves a lazily constructed default port. Explicit constructor or DI injection takes precedence over that default, while a missing platform registration leaves a deterministic in-memory fallback.

Sources: [zuraffa_permissions.dart](packages/zuraffa_permissions/lib/zuraffa_permissions.dart#L1-L10), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L99-L118), [zuraffa_permissions_android.dart](packages/zuraffa_permissions_android/lib/zuraffa_permissions_android.dart#L4-L12)

## The Two Registration Seams

The first seam belongs to `ZuraffaPermissionsPlatform`. Its static `instance` starts as `DefaultZuraffaPermissionsPlatform`, and its token-verified setter permits a federated implementation to replace that fallback. The second seam is the private `_platformPortFactory` in the app-facing package: a platform package installs a callback that creates `MethodChannelPermissionAdapter`, while `_defaultPermissionPort()` invokes the callback or creates `InMemoryPermissionAdapter` when no callback exists. These are complementary rather than redundant: the first controls **how bytes reach native code**, and the second controls **which `PermissionPort` application-facing services consume**.

This separation also prevents an inverted dependency. The platform-interface package depends on the main package for `PermissionPort`, `PermissionStatus`, and `PermissionRequestResult`; the main package does not depend upward on a native implementation. Consequently, the contract remains pure Dart, and platform packages can be added without introducing a dependency cycle.

Sources: [permission_platform_interface.dart](packages/zuraffa_permissions_platform_interface/lib/src/permission_platform_interface.dart#L24-L41), [permission_platform_interface.dart](packages/zuraffa_permissions_platform_interface/lib/src/permission_platform_interface.dart#L56-L73), [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L1-L25), [tdd-profile.md](.specify/memory/tdd-profile.md#L92-L104)

```mermaid
flowchart LR
    App[Application main] --> DI[registerPermissionDependencies]
    Flutter[Flutter plugin startup] --> Reg[Platform registerWith]
    Reg --> Instance[ZuraffaPermissionsPlatform.instance]
    Reg --> Factory[Platform port factory]
    DI --> Resolve{Explicit port injected?}
    Resolve -- Yes --> Explicit[Injected PermissionPort]
    Resolve -- No --> Default[Default port factory]
    Default --> Factory
    Factory -- Registered --> Method[MethodChannelPermissionAdapter]
    Factory -- Absent --> Memory[InMemoryPermissionAdapter]
    Method --> Instance
    Instance --> Channel[MethodChannel zuraffa_permissions]
    Channel --> Native[Kotlin or Swift plugin]
```

## What registerWith() Actually Does

All three shipped federated packages expose the same registration class and sequence. Android declares `ZuraffaPermissionsAndroid`, iOS declares `ZuraffaPermissionsIOS`, and macOS declares `ZuraffaPermissionsMacOS`; each package’s `pubspec.yaml` identifies that class as its `dartPluginClass`. The method performs exactly two assignments: it installs `MethodChannelZuraffaPermissions` as the platform interface instance, then installs a factory that returns `MethodChannelPermissionAdapter`. It does not construct a `PermissionService`, register scope entities, or populate GetIt.

The shared `MethodChannelZuraffaPermissions` client uses the single channel name `zuraffa_permissions` and invokes `checkPermissions`, `requestPermissions`, and `openSettings`. Because every platform package installs the same client, native behavior can differ while the Dart protocol remains identical. The platform-specific native plugin is selected by Flutter’s plugin machinery rather than by application-side conditional switches.

Sources: [zuraffa_permissions_android.dart](packages/zuraffa_permissions_android/lib/zuraffa_permissions_android.dart#L8-L12), [zuraffa_permissions_ios.dart](packages/zuraffa_permissions_ios/lib/zuraffa_permissions_ios.dart#L8-L12), [zuraffa_permissions_macos.dart](packages/zuraffa_permissions_macos/lib/zuraffa_permissions_macos.dart#L8-L12), [zuraffa_permissions_android/pubspec.yaml](packages/zuraffa_permissions_android/pubspec.yaml#L12-L25), [zuraffa_permissions_ios/pubspec.yaml](packages/zuraffa_permissions_ios/pubspec.yaml#L12-L24), [zuraffa_permissions_macos/pubspec.yaml](packages/zuraffa_permissions_macos/pubspec.yaml#L12-L24), [method_channel_zuraffa_permissions.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_zuraffa_permissions.dart#L9-L36)

| Package | Dart registration class | Installed platform instance | Installed port factory |
|---|---|---|---|
| Android | `ZuraffaPermissionsAndroid` | `MethodChannelZuraffaPermissions` | `MethodChannelPermissionAdapter` |
| iOS | `ZuraffaPermissionsIOS` | `MethodChannelZuraffaPermissions` | `MethodChannelPermissionAdapter` |
| macOS | `ZuraffaPermissionsMacOS` | `MethodChannelZuraffaPermissions` | `MethodChannelPermissionAdapter` |
| No federated package | None | `DefaultZuraffaPermissionsPlatform` | None |
| Pure-Dart host | None | `DefaultZuraffaPermissionsPlatform` | None; default port is in-memory |

## Default-Port Resolution and Precedence

`PermissionService` resolves its port at construction time through `port ?? _defaultPermissionPort()`. This means an explicitly supplied port is authoritative; otherwise, the service invokes the currently registered factory once and stores the returned object in the final `port` field. The same precedence is exposed by `registerPermissionDependencies`: its optional `port` argument wins over `_defaultPermissionPort()`, and the resulting `PermissionPort` is registered as a lazy singleton. The `PermissionService` singleton then receives that resolved port and the registered scope registry.

The factory is lazy in two distinct senses. First, platform registration only stores a callback; it does not create the adapter. Second, GetIt’s `registerLazySingleton` does not create the port until resolution. In a normal federated application, Flutter has already run `registerWith()` before `main()` calls `registerPermissionDependencies(GetIt.instance)`, so the first resolution creates the method-channel-backed port. In a pure-Dart test or host, the fallback is created instead.

| Resolution context | Explicit `port` argument | Factory state | Resolved port |
|---|---|---|---|
| Application with Android, iOS, or macOS dependency | Absent | Installed by `registerWith()` | `MethodChannelPermissionAdapter` |
| Pure-Dart test or unsupported host | Absent | Not installed | `InMemoryPermissionAdapter` |
| Custom application wiring | Supplied | Any state | The supplied port |
| Direct `PermissionService` construction | Supplied to constructor | Any state | The supplied port |
| Direct construction without a port | None | Installed or absent | Factory result or in-memory adapter |

The final row is intentional: default-port selection is not hidden inside `PermissionService`; both direct construction and DI use the same `_defaultPermissionPort()` function. This gives tests and application composition roots one consistent rule.

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L66-L75), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L107-L118), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L127-L151), [main.dart](packages/zuraffa_permissions/example/lib/main.dart#L7-L20), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L321-L370)

## From the Default Port to Native Code

Once `MethodChannelPermissionAdapter` is selected, its constructor captures either an injected `ZuraffaPermissionsPlatform` or the registered static instance. `check()` and `request()` delegate scope lists to that platform object, and `openSettings()` delegates directly. The adapter then converts the wire-status string into the typed application enum; unknown or absent values degrade to `undetermined`, preserving forward compatibility with newer native status vocabularies.

The platform object installed by `registerWith()` is `MethodChannelZuraffaPermissions`, so the call path is concrete: `PermissionService` → `MethodChannelPermissionAdapter` → `ZuraffaPermissionsPlatform.instance` → `MethodChannel('zuraffa_permissions')` → native plugin. The native plugin is the only part selected outside Dart’s default-port logic.

Sources: [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L19-L60), [method_channel_zuraffa_permissions.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_zuraffa_permissions.dart#L9-L40), [method_channel_port_test.dart](packages/zuraffa_permissions_platform_interface/test/method_channel_port_test.dart#L389-L420)

## Composition Root and Scope Registration

`registerPermissionDependencies` is the application’s composition root, not part of Flutter’s federated registration callback. It registers the selected `PermissionPort`, a `PermissionScopeRegistry`, `PermissionService`, and `PermissionScopeRepository` as lazy singletons, then calls generated `setupDependencies(getIt)` to add datasources, repositories, and use cases. Scope registration is consequently a separate concern: the registry starts with eleven built-ins and rejects duplicate custom IDs, while the permission port determines where check and request calls ultimately travel.

This distinction matters when diagnosing behavior. A registered custom scope can pass `PermissionService.request()`’s registry validation and still receive `undetermined` from a fallback port. Conversely, a real method-channel port does not make an unknown scope valid; `PermissionService` rejects it before invoking the port. Registration therefore answers two different questions: **whether a scope is known to the application**, and **which adapter can resolve that scope with the OS**.

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L17-L55), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L77-L96), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L120-L151), [index.dart](packages/zuraffa_permissions/lib/src/di/index.dart#L1-L18)

## Lifecycle, Fallbacks, and Failure Semantics

The registration lifecycle is ordered by Flutter and the application, not by lazy port construction alone. A federated plugin registration mutates process-wide static state before application composition; application composition captures the selected port into its service locator. If no plugin registration occurs, there are two safe fallback layers: the platform interface returns `undetermined` and cannot open settings, while the app-facing default uses `InMemoryPermissionAdapter`. The latter is more useful for tests because its state can be explicitly prepared.

Tests make these boundaries observable. The platform-interface suite verifies that the default instance is safe, that assignment changes reads, and that an injected platform overrides the registered instance. The main-package suite installs a distinguishable factory result, proves that DI resolves that exact object, and separately proves that an explicitly injected port wins over the factory. The factory has no unregister operation, so test isolation is achieved by replacing it with an in-memory-producing factory during teardown.

Sources: [method_channel_port_test.dart](packages/zuraffa_permissions_platform_interface/test/method_channel_port_test.dart#L50-L62), [method_channel_port_test.dart](packages/zuraffa_permissions_platform_interface/test/method_channel_port_test.dart#L97-L181), [method_channel_port_test.dart](packages/zuraffa_permissions_platform_interface/test/method_channel_port_test.dart#L389-L420), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L321-L370), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L388-L393)

## Continue Reading

Next, follow the native boundary in [The Wire Protocol: Platform Interface, MethodChannel, and Status Bridging](13-the-wire-protocol-platform-interface-methodchannel-and-status-bridging). For the generated locator and use-case graph assembled after default-port selection, read [Dependency Injection: GetIt, Generated Service Locator, and Use-Case Wiring](14-dependency-injection-getit-generated-service-locator-and-use-case-wiring). To understand why this registration seam keeps the central contract independent of native technology, return to [Ports and Adapters: Why the Contract Is Technology-Agnostic](11-ports-and-adapters-why-the-contract-is-technology-agnostic).