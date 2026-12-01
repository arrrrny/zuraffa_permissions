Dependency injection in `zuraffa_permissions` is not a hand-maintained container — it is a **generated service locator** built on the `GetIt` that ships inside the Zuraffa framework. Every file under `lib/src/di/` carries a `// GENERATED - DO NOT EDIT` banner, and the wiring follows a strict three-layer cascade: datasources → repositories → use cases. This page explains where `GetIt` actually comes from, how the generated registration modules compose the object graph, the two public entry points that trigger wiring, and how the container is tested and consumed by the example app. It is the plumbing behind the clean-architecture layers described in [Ports and Adapters: Why the Contract Is Technology-Agnostic](11-ports-and-adapters-why-the-contract-is-technology-agnostic) and [Federated Registration: From registerWith() to the Default Port](12-federated-registration-from-registerwith-to-the-default-port).

Sources: [service_locator.dart](packages/zuraffa_permissions/lib/src/di/service_locator.dart#L1-L11), [index.dart](packages/zuraffa_permissions/lib/src/di/index.dart#L1-L19)

## Where GetIt Actually Comes From

The first architectural surprise is that `zuraffa_permissions` has **no direct dependency on `get_it`**. Its `pubspec.yaml` declares only `json_annotation`, `zorphy_annotation`, and `zuraffa` as runtime dependencies — `GetIt` is re-exported from the framework package rather than pulled in directly. The generated `service_locator.dart` makes this explicit: it imports `package:zuraffa/zuraffa.dart`, re-exports `GetIt` from it, and exposes a single shared instance as `final GetIt getIt = GetIt.instance`. This keeps the permission package's dependency surface minimal and ties its container lifetime to the host application's Zuraffa container, so a capability package and the app share one registry rather than two competing ones.

```mermaid
graph LR
    Z["zuraffa ^7.6.1"] -->|re-exports| G["GetIt"]
    G --> SL["service_locator.dart<br/>getIt = GetIt.instance"]
    SL --> DI["lib/src/di/**"]
    P["zuraffa_permissions<br/>pubspec.yaml"] -.->|no direct get_it| Z
```

Because the locator is a re-export, any consumer that already depends on Zuraffa can resolve permission use cases from the same `GetIt.instance` the rest of the application uses — no second container, no bridge. The framework requirement that "all business logic runs through Zuraffa use cases resolvable from GetIt (FR-004)" is satisfied by construction rather than by an added package.

Sources: [pubspec.yaml](packages/zuraffa_permissions/pubspec.yaml#L1-L39), [service_locator.dart](packages/zuraffa_permissions/lib/src/di/service_locator.dart#L1-L11), [zuraffa_permissions.dart](packages/zuraffa_permissions/lib/zuraffa_permissions.dart#L12-L17)

## The Generated Service Locator: A Three-Layer Cascade

All nineteen files under `lib/src/di/` are machine-generated (each begins with `// GENERATED - DO NOT EDIT`), produced by the Zorphy builder configured in `build.yaml` for `lib/src/**`. The generator emits one registration function per component plus an aggregating `index.dart` per layer. The top-level `setupDependencies(GetIt)` is the single orchestrator: it calls `registerAllDataSources`, then `registerPermissionRepositories`, then `registerAllUseCases`, in that order. Ordering matters because later layers resolve earlier ones through `getIt<T>()` constructor lookups — repositories need datasources, use cases need repositories.

```mermaid
graph TD
    SD["setupDependencies(getIt)"]
    SD --> DS["registerAllDataSources"]
    SD --> RP["registerPermissionRepositories"]
    SD --> UC["registerAllUseCases"]
    DS --> DS1["InMemoryPermissionStore + 5 datasources"]
    DS --> DS2["PermissionScopeRemoteDataSource"]
    RP --> R1["5 × Data*Repository"]
    UC --> U1["12 × *UseCase"]
    R1 -->|getIt DataSource| DS1
    U1 -->|getIt Repository| R1
```

The three layers register a precise, countable set of singletons. The datasource layer registers a shared `InMemoryPermissionStore` plus five datasources that all take that same store instance, and a separate remote datasource for scopes. The repository layer registers five `Data*Repository` implementations, each wrapping one datasource. The use-case layer registers twelve use cases, each pulling the repositories it needs.

| Layer | Registration function | Singletons registered | Depends on |
|-------|----------------------|-----------------------|------------|
| Datasources | `registerAllDataSources` | `InMemoryPermissionStore`, `PermissionDataSource`, `RoleDataSource`, `UserPermissionDataSource`, `UserRoleDataSource`, `RolePermissionDataSource`, `PermissionScopeRemoteDataSource` | nothing (roots) |
| Repositories | `registerPermissionRepositories` | `PermissionRepository`, `RoleRepository`, `UserPermissionRepository`, `UserRoleRepository`, `RolePermissionRepository` | datasources |
| Use cases | `registerAllUseCases` | 12 use cases (`CheckPermission`, `ListUserPermissions`, `CreatePermissionScope`, …) | repositories |

Sources: [index.dart](packages/zuraffa_permissions/lib/src/di/index.dart#L1-L19), [datasources/index.dart](packages/zuraffa_permissions/lib/src/di/datasources/index.dart#L1-L13), [usecases/index.dart](packages/zuraffa_permissions/lib/src/di/usecases/index.dart#L1-L33), [build.yaml](packages/zuraffa_permissions/build.yaml#L1-L19)

## The Registration Convention: Lazy Singletons and Constructor Injection

Every generated registration uses the identical idiom: `getIt.registerLazySingleton<T>(() => T(getIt<Dep1>(), getIt<Dep2>(), …))`. Two properties define the container's behavior. **Lazy** means nothing is constructed at registration time — the closure runs on first `getIt<T>()` resolution, so wiring the graph is cheap and side-effect-free until something actually asks for a use case. **Singleton** means each type is constructed once and cached, so the five datasources that all receive `getIt<InMemoryPermissionStore>()` share one store instance and therefore observe consistent in-memory state.

The dependency wiring is pure constructor injection expressed through the container. `CheckPermissionUseCase` resolves three repositories; `ListUserPermissionsUseCase` resolves four; the simpler use cases resolve exactly one. There are no service-locator calls buried inside business logic — the locator appears only in the generated registration closures, keeping the domain classes ignorant of `GetIt`.

```mermaid
graph LR
    subgraph "Resolved lazily on first access"
    CP["CheckPermissionUseCase"] --> UPR["UserPermissionRepository"]
    CP --> UUR["UserRoleRepository"]
    CP --> RPR["RolePermissionRepository"]
    LUP["ListUserPermissionsUseCase"] --> UPR
    LUP --> UUR
    LUP --> RPR
    LUP --> PR["PermissionRepository"]
    end
```

The shared-store pattern is the subtle payoff: because `InMemoryPermissionStore` is a singleton injected into all five datasources, a role granted through `RoleDataSource` is immediately visible to `UserRoleDataSource` and to the use cases that read them. The container is what guarantees that a single logical database backs the whole in-memory stack.

Sources: [in_memory_permission_store_di.dart](packages/zuraffa_permissions/lib/src/di/datasources/in_memory_permission_store_di.dart#L11-L30), [check_permission_usecase_di.dart](packages/zuraffa_permissions/lib/src/di/usecases/check_permission_usecase_di.dart#L9-L17), [list_user_permissions_usecase_di.dart](packages/zuraffa_permissions/lib/src/di/usecases/list_user_permissions_usecase_di.dart#L10-L19), [create_permission_usecase_di.dart](packages/zuraffa_permissions/lib/src/di/usecases/create_permission_usecase_di.dart#L7-L11)

## Two Entry Points: `setupDependencies` vs `registerPermissionDependencies`

There are two ways to populate the container, and they serve different audiences. `setupDependencies(getIt)` is the **generated, low-level** entry — it wires only datasources, repositories, and use cases. It knows nothing about `PermissionPort`, `PermissionScopeRegistry`, or `PermissionService`, because those are the app-facing layer, not generated domain plumbing.

`registerPermissionDependencies(getIt, {port, registry})` is the **public, hand-friendly** entry defined in `permission_service.dart`. It registers the app-facing trio — `PermissionPort`, `PermissionScopeRegistry`, and `PermissionService` (the last resolving the first two from the container) — plus the `PermissionScopeRepository` that the generated repository layer omits, and then delegates to `setupDependencies(getIt)` to complete the domain stack. This is the function application code and the example app actually call, and it is the one that satisfies FR-007 ("DI registration MUST wire port + adapter + usecases onto GetIt").

| | `setupDependencies` | `registerPermissionDependencies` |
|---|---|---|
| Origin | Generated (`di/index.dart`) | Hand-written (`permission_service.dart`) |
| Wires | datasources, repositories, use cases | port, registry, service, scope repository **+** calls `setupDependencies` |
| Accepts overrides | no | `port`, `registry` parameters |
| Typical caller | `registerPermissionDependencies` | app `main()`, tests |

Sources: [index.dart](packages/zuraffa_permissions/lib/src/di/index.dart#L12-L16), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L120-L152), [spec.md](specs/001-permission-port/spec.md#L19)

## Default Port Selection and the Federated Factory

`registerPermissionDependencies` does not hard-code a platform adapter. The `PermissionPort` it registers resolves to `port ?? _defaultPermissionPort()`, and `_defaultPermissionPort()` returns `_platformPortFactory?.call() ?? InMemoryPermissionAdapter()`. The module-level `_platformPortFactory` is set by `setPlatformPermissionPortFactory`, which the federated platform packages (`zuraffa_permissions_android` / `_ios` / `_macos`) invoke from their `registerWith()` at app startup. Until a platform package registers, the container stays pure Dart and defaults to the in-memory adapter — which is exactly why the package tests without a platform (FR-006) and why the same wiring works in a simulator and on a device.

The precedence order is deliberate and testable: an explicitly injected `port` argument wins over the factory, and the factory wins over the in-memory default. This three-tier fallback is what lets the outcome-matrix example app run one tab on the live method-channel stack and another on the pure-Dart simulator while sharing the same `PermissionService` API.

```mermaid
graph TD
    RPD["registerPermissionDependencies(port?)"] --> Q{"port arg given?"}
    Q -->|yes| INJ["injected port"]
    Q -->|no| FAC{"_platformPortFactory set?"}
    FAC -->|yes| PLAT["platform adapter<br/>(registerWith)"]
    FAC -->|no| MEM["InMemoryPermissionAdapter"]
```

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L99-L118), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L132-L150), [main.dart](packages/zuraffa_permissions/example/lib/main.dart#L7-L21)

## Testing the Container

Because `registerLazySingleton` rejects re-registration on a shared instance, the test suite never reuses `GetIt.instance` across cases. The helper `getItForTest()` returns `GetIt.asNewInstance()`, giving each test a pristine container; the migration tests that do use the shared instance call `getIt.reset()` before and after. This isolation is what lets the suite assert the full graph — that `CheckPermissionUseCase`, `AssignRoleToUserUseCase`, `ListUserPermissionsUseCase`, and the repositories are all `isRegistered`, that the default store is the in-memory one, and that an injected adapter or factory-supplied port is the instance the container actually resolves (`identical(getIt<PermissionPort>(), fake)`).

The tests pin three guarantees: the stack resolves end-to-end from `registerPermissionDependencies`; an injected custom adapter is honored; and the permission-scope use cases (`GetPermissionScopeListUseCase`, `GetPermissionScopeUseCase`, `CreatePermissionScopeUseCase`) are wired by the same call. Together they lock the generated locator to the behavior the clean-architecture layers depend on.

Sources: [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L283-L318), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L388-L393), [zuraffa_migration_test.dart](packages/zuraffa_permissions/test/zuraffa_migration_test.dart#L313-L335)

## Consuming the Container in an App

The example app demonstrates the intended consumption pattern in three lines: `registerPermissionDependencies(GetIt.instance)` runs in `main()` before `runApp`, and the live tab then resolves its `PermissionService` from the instance the container registered. Because the platform adapters register their port factory during Flutter startup, the live tab exercises the real OS permission flow, while the simulator tab drives a fresh in-memory service. The application never touches `registerLazySingleton` directly — it calls the one public entry point and reads the fully-wired service back out.

Sources: [main.dart](packages/zuraffa_permissions/example/lib/main.dart#L18-L40)

## Where to Go Next

The container is the mechanism; the layers it wires are the substance. To understand why use cases depend on abstract repositories rather than concrete datasources, read [Ports and Adapters: Why the Contract Is Technology-Agnostic](11-ports-and-adapters-why-the-contract-is-technology-agnostic). To see how the platform packages plug into the `_platformPortFactory` this page describes, continue with [Federated Registration: From registerWith() to the Default Port](12-federated-registration-from-registerwith-to-the-default-port). For the entities and serialization that the Zorphy builder also generates alongside this DI code, see [Zorphy Code Generation: Entities, Serialization, and Build Pipeline](18-zorphy-code-generation-entities-serialization-and-build-pipeline), and for the RBAC use cases the container resolves, see [RBAC Layer: Entities, Datasources, Repositories, and Access-Control Use Cases](17-rbac-layer-entities-datasources-repositories-and-access-control-use-cases).