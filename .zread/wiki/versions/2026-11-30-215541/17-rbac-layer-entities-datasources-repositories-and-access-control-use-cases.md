While the device-facing permission port governs OS capability prompts (`check`, `request`, `openSettings`), `zuraffa_permissions` simultaneously implements a complete, pure-Dart **Role-Based Access Control (RBAC)** layer (FR-001, FR-002, FR-003, FR-007) that models application-level authorization independently of platform channels. Built on clean architectural boundaries and generated via the `zfa` CLI and Zorphy annotations, the RBAC layer decomposes authorization into five immutable domain entities, abstract datasource and repository contracts, concrete in-memory datasource adapters backed by a shared `InMemoryPermissionStore`, and ten composable use cases—including two custom access-control resolution use cases (`CheckPermissionUseCase` and `ListUserPermissionsUseCase`) that evaluate direct user grants and role-inherited permissions with zero Flutter or platform dependencies. Understanding how these layers interlock is essential for extending persistence backends, auditing effective user privileges, or debugging role-permission resolution in Zuraffa applications.
Sources: [zuraffa_permissions.dart](packages/zuraffa_permissions/lib/zuraffa_permissions.dart#L1-L55)
Sources: [spec.md](specs/001-permission-port/spec.md#L11-L21)

## Architectural Overview of the RBAC Subsystem
At first principles, the RBAC layer separates **what** an authorization model stores (Entities), **how** data is queried and mutated (Datasources and Repositories), and **what** business rules operate over that data (Use Cases). Every RBAC component resides in pure Dart under `packages/zuraffa_permissions/lib/src` and is exported through the package root or resolved via `GetIt`, ensuring that authorization logic can be unit-tested and executed server-side or on-device without initializing Flutter bindings or platform channels. Unlike the device capability scopes covered in [Scope Entities, Platform Groups, and Registry Duplicate Protection](16-scope-entities-platform-groups-and-registry-duplicate-protection), which map directly to OS prompts, RBAC permissions link to a `scopeId` string while introducing named capabilities (`Permission`), named permission bundles (`Role`), and two distinct assignment paths: direct user grants (`UserPermission`) and role-based grants (`UserRole` + `RolePermission`).
Sources: [permission.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission/permission.dart#L6-L22)
Sources: [zuraffa_permissions.dart](packages/zuraffa_permissions/lib/zuraffa_permissions.dart#L12-L18)

The following architectural diagram illustrates the top-down dependency flow across the RBAC layers, from Use Cases down through Repository interfaces, Datasource contracts, concrete In-Memory adapters, and the shared state container:

```mermaid
graph TD
    subgraph DomainLayer ["Domain Layer (Pure Dart Contracts & Logic)"]
        UC_Create["CRUD Use Cases\n(CreatePermission, CreateRole,\nGrantPermissionToRole/ User,\nAssignRoleToUser, etc.)"]
        UC_AC["Access-Control Use Cases\n(CheckPermissionUseCase,\nListUserPermissionsUseCase)"]
        Repos["Repository Interfaces\n(Permission, Role, UserPermission,\nUserRole, RolePermission)"]
        Entities["Zorphy Entities\n(Permission, Role, UserPermission,\nUserRole, RolePermission)"]
    end

    subgraph DataLayer ["Data Layer (Generated Implementations & In-Memory Store)"]
        DataRepos["Data*Repository Classes\n(with Loggable, FailureHandler)"]
        DataSources["DataSource Interfaces\n(with Loggable, FailureHandler)"]
        InMemDS["InMemory*DataSource Classes\n(InMemoryPermissionStoreOps)"]
        Store["InMemoryPermissionStore\n(5 Concurrent Map Registries)"]
    end

    subgraph DiLayer ["Dependency Injection Layer (GetIt)"]
        Setup["setupDependencies(getIt)\n(-> registerPermissionDependencies)"]
    end

    UC_Create --> Repos
    UC_AC --> Repos
    UC_AC --> Entities
    Repos -.-> DataRepos
    DataRepos --> DataSources
    DataSources -.-> InMemDS
    InMemDS --> Store
    Setup --> DataRepos
    Setup --> UC_Create
    Setup --> UC_AC
    Entities -.-> UC_Create
```

Each layer is wired through constructor injection and registered as a `registerLazySingleton` in `GetIt`, as detailed in [Dependency Injection: GetIt, Generated Service Locator, and Use-Case Wiring](14-dependency-injection-getit-generated-service-locator-and-use-case-wiring).
Sources: [index.dart](packages/zuraffa_permissions/lib/src/di/index.dart#L12-L18)
Sources: [in_memory_permission_store_di.dart](packages/zuraffa_permissions/lib/src/di/datasources/in_memory_permission_store_di.dart#L11-L30)

## Domain Entities and Composite Key Modeling
The RBAC domain model consists of five Zorphy-annotated abstract classes (`@Zorphy(generateJson: true, generateCompareTo: true)`) declared in `lib/src/domain/entities/`. Each abstract class (prefixed with `$` in source, e.g., `$Permission`) is paired via `part` directives with a generated `.zorphy.dart` concrete class and a `.g.dart` `json_serializable` adapter, a code generation mechanism explored in depth in [Zorphy Code Generation: Entities, Serialization, and Build Pipeline](18-zorphy-code-generation-entities-serialization-and-build-pipeline). What distinguishes the RBAC entities structurally is their primary key topology: `Permission` and `Role` are **single-key aggregate roots** keyed by a unique `String id`, whereas `UserPermission`, `UserRole`, and `RolePermission` are **composite-key join records** whose identity is defined by an ordered pair of foreign-key strings.
Sources: [permission.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission/permission.dart#L1-L23)
Sources: [role.dart](packages/zuraffa_permissions/lib/src/domain/entities/role/role.dart#L1-L20)

`Permission` represents a discrete, named capability (`id`, `name`, `description`, `scopeId`) that bridges the RBAC model to the device permission taxonomy by referencing a `PermissionScope.id` (such as `camera` or a custom scope identifier). `Role` (`id`, `name`, `description`) acts as a named collection of permissions, deliberately avoiding direct list embedding so that role-to-permission associations are normalized into a separate join entity (`RolePermission`). By keeping `Role` free of nested permission collections, the schema ensures referential integrity and allows permissions to be shared across multiple roles without duplication.
Sources: [permission.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission/permission.dart#L10-L22)
Sources: [role.dart](packages/zuraffa_permissions/lib/src/domain/entities/role/role.dart#L6-L19)

The three join entities encode temporal metadata and composite identities using epoch millisecond timestamps (`int`). `UserPermission` records a direct grant to a user via `(userId, permissionId)` plus `grantedAt`, while `UserRole` records a role assignment via `(userId, roleId)` plus `assignedAt`. `RolePermission` records that a role contains a permission via `(roleId, permissionId)` without a timestamp field, reflecting static role definition membership rather than time-stamped user events. In the generated `.zorphy.dart` files, these entities receive structural equality (`operator ==` and `hashCode` via `Object.hash`), immutable `copyWith` and `patchWith*` builders, typed `Field<T, V>` descriptors (e.g., `UserPermissionFields.userId`), and `toJson()` / `fromJson()` serialization.
Sources: [user_permission.dart](packages/zuraffa_permissions/lib/src/domain/entities/user_permission/user_permission.dart#L6-L18)
Sources: [user_role.dart](packages/zuraffa_permissions/lib/src/domain/entities/user_role/user_role.dart#L6-L18)
Sources: [role_permission.dart](packages/zuraffa_permissions/lib/src/domain/entities/role_permission/role_permission.dart#L6-L15)
Sources: [user_permission.zorphy.dart](packages/zuraffa_permissions/lib/src/domain/entities/user_permission/user_permission.zorphy.dart#L11-L27)

The table below summarizes the five RBAC entities, their fields, key structure, and corresponding Zorphy generated classes:

| Entity Class | Source Abstract Class | Fields | Key Structure | Generated Concrete Class | Role in RBAC |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`Permission`** | `$Permission` | `id`, `name`, `description`, `scopeId` | Single (`id`) | `Permission` (`permission.zorphy.dart`) | Atomic capability linked to a `PermissionScope.id` |
| **`Role`** | `$Role` | `id`, `name`, `description` | Single (`id`) | `Role` (`role.zorphy.dart`) | Named bundle of permissions |
| **`UserPermission`** | `$UserPermission` | `userId`, `permissionId`, `grantedAt` | Composite (`userId::permissionId`) | `UserPermission` (`user_permission.zorphy.dart`) | Direct, timestamped permission grant to a user |
| **`UserRole`** | `$UserRole` | `userId`, `roleId`, `assignedAt` | Composite (`userId::roleId`) | `UserRole` (`user_role.zorphy.dart`) | Timestamped role assignment to a user |
| **`RolePermission`** | `$RolePermission` | `roleId`, `permissionId` | Composite (`roleId::permissionId`) | `RolePermission` (`role_permission.zorphy.dart`) | Static membership of a permission inside a role |

Sources: [permission.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission/permission.dart#L10-L22)
Sources: [role.dart](packages/zuraffa_permissions/lib/src/domain/entities/role/role.dart#L9-L19)
Sources: [user_permission.dart](packages/zuraffa_permissions/lib/src/domain/entities/user_permission/user_permission.dart#L8-L18)
Sources: [user_role.dart](packages/zuraffa_permissions/lib/src/domain/entities/user_role/user_role.dart#L8-L18)
Sources: [role_permission.dart](packages/zuraffa_permissions/lib/src/domain/entities/role_permission/role_permission.dart#L8-L15)

## Datasource Contracts and the In-Memory Permission Store
Persistence in the RBAC layer is abstracted behind five abstract datasource classes (`PermissionDataSource`, `RoleDataSource`, `UserPermissionDataSource`, `UserRoleDataSource`, and `RolePermissionDataSource`), all generated by `zfa` under `lib/src/data/datasources/` and mixed with `Loggable` and `FailureHandler` from `package:zuraffa/zuraffa.dart`. Single-key datasources (`PermissionDataSource` and `RoleDataSource`) expose `get`, `getList`, and `create`, whereas composite-key datasources (`UserPermissionDataSource`, `UserRoleDataSource`, and `RolePermissionDataSource`) additionally expose `delete(QueryParams<T>)` to revoke grants, unassign roles, or remove role memberships. All methods accept Zuraffa's generic `QueryParams<T>` and `ListQueryParams<T>` wrappers (which carry `params`, `limit`, and `offset`) and return `Future` values.
Sources: [permission_datasource.dart](packages/zuraffa_permissions/lib/src/data/datasources/permission/permission_datasource.dart#L1-L13)
Sources: [role_datasource.dart](packages/zuraffa_permissions/lib/src/data/datasources/role/role_datasource.dart#L1-L13)
Sources: [user_permission_datasource.dart](packages/zuraffa_permissions/lib/src/data/datasources/user_permission/user_permission_datasource.dart#L1-L14)

To satisfy FR-002 (running the entire access-control layer without a platform), `in_memory_permission_store.dart` provides both the shared state container `InMemoryPermissionStore` and five concrete `InMemory*DataSource` implementations. `InMemoryPermissionStore` holds five mutable Dart `Map<String, T>` instances (`permissions`, `roles`, `userPermissions`, `userRoles`, `rolePermissions`) and a `clear()` method that atomically flushes all five maps between test runs. All five in-memory datasources receive the same `InMemoryPermissionStore` instance via their constructors, guaranteeing that cross-entity queries (such as checking a user's roles and then checking a role's permissions) operate on a consistent snapshot of application state.
Sources: [in_memory_permission_store.dart](packages/zuraffa_permissions/lib/src/data/datasources/permission_store/in_memory_permission_store.dart#L14-L38)
Sources: [in_memory_permission_store_di.dart](packages/zuraffa_permissions/lib/src/di/datasources/in_memory_permission_store_di.dart#L11-L30)

Composite keys in `InMemoryPermissionStore` are constructed deterministically using `InMemoryStoreOps.keyOf(params, keys)`, which validates that every required key is present as a non-empty `String` (throwing `ZuraffaPlatformException(code: 'invalid_query')` otherwise) and joins the values with a `::` delimiter. For example, `InMemoryUserPermissionDataSource` keys grants as `'$userId::$permissionId'`, `InMemoryUserRoleDataSource` keys assignments as `'$userId::$roleId'`, and `InMemoryRolePermissionDataSource` keys memberships as `'$roleId::$permissionId'`. Lookups via `get` or `delete` on a missing composite key throw `ZuraffaPlatformException(code: 'not_found')`, while `delete` removes the entry and returns `Future<void>`.
Sources: [in_memory_permission_store.dart](packages/zuraffa_permissions/lib/src/data/datasources/permission_store/in_memory_permission_store.dart#L40-L65)
Sources: [in_memory_permission_store.dart](packages/zuraffa_permissions/lib/src/data/datasources/permission_store/in_memory_permission_store.dart#L175-L224)

Filtering and pagination in `getList` are handled by `InMemoryStoreOps.filter<T>`, which evaluates every entry in `params.params` against a field projection map returned by `fields(item)` and subsequently applies `offset` (`skip`) and `limit` (`take`). Duplicate prevention is enforced at insertion time in `create`: `InMemoryPermissionDataSource` and `InMemoryRoleDataSource` reject duplicate `id` keys with `code: 'duplicate_id'`, while the three join datasources reject duplicate pairs with specialized error codes (`duplicate_grant`, `duplicate_assignment`, and `duplicate_membership`).
Sources: [in_memory_permission_store.dart](packages/zuraffa_permissions/lib/src/data/datasources/permission_store/in_memory_permission_store.dart#L66-L90)
Sources: [in_memory_permission_store.dart](packages/zuraffa_permissions/lib/src/data/datasources/permission_store/in_memory_permission_store.dart#L119-L164)

The following sequence diagram illustrates the interaction between a caller, an `InMemory*DataSource`, `InMemoryStoreOps`, and `InMemoryPermissionStore` during a `create` and `getList` operation:

```mermaid
sequenceDiagram
    participant Caller as Use Case / Repository
    participant DS as InMemory*DataSource
    participant Ops as InMemoryStoreOps
    participant Store as InMemoryPermissionStore

    Caller->>DS: create(entity)
    DS->>Ops: keyOf / id check
    Ops-->>DS: compositeKey (if join) or id
    DS->>Store: containsKey(key)
    alt Key already exists
        Store-->>DS: true
        DS-->>Caller: throw ZuraffaPlatformException (duplicate_*)
    else Key is new
        Store-->>DS: false
        DS->>Store: map[key] = entity
        DS-->>Caller: return entity
    end

    Caller->>DS: getList(ListQueryParams(params, limit, offset))
    DS->>Ops: filter(store.values, params, fields, limit, offset)
    Ops-->>DS: filtered & paginated List<T>
    DS-->>Caller: return List<T>
```

Sources: [in_memory_permission_store.dart](packages/zuraffa_permissions/lib/src/data/datasources/permission_store/in_memory_permission_store.dart#L92-L337)

## Repository Layer: Generated Abstractions and Data Decorators
Sitting between the domain use cases and the datasources, the repository layer follows the **Repository + Data Mapper** pattern generated by `zfa`. For each RBAC entity, `zfa` generates a domain abstract class in `lib/src/domain/repositories/` (e.g., `PermissionRepository`) and a concrete implementation in `lib/src/data/repositories/` prefixed with `Data` (e.g., `DataPermissionRepository`). Every `Data*Repository` mixes in `Loggable` and `FailureHandler`, holds a single final reference to its corresponding `*DataSource` (`final PermissionDataSource _dataSource`), and delegates each repository method 1-to-1 to the underlying datasource without mutating arguments or catching exceptions.
Sources: [permission_repository.dart](packages/zuraffa_permissions/lib/src/domain/repositories/permission_repository.dart#L1-L15)
Sources: [data_permission_repository.dart](packages/zuraffa_permissions/lib/src/data/repositories/data_permission_repository.dart#L1-L34)

Because `Data*Repository` classes depend only on the abstract `*DataSource` interface, swapping `InMemoryPermissionStore` for a persistent backend (such as SQLite, Hive, or a REST client) requires implementing the five `*DataSource` contracts and re-registering them in `GetIt`, leaving every repository and use case untouched. Note also the namespace collision guard in `DataRoleRepository` and `RoleDataSource` (`import 'package:zuraffa/zuraffa.dart' hide Role;`), which prevents Zuraffa's framework-level `Role` export from clashing with the domain `Role` entity.
Sources: [data_role_repository.dart](packages/zuraffa_permissions/lib/src/data/repositories/data_role_repository.dart#L1-L34)
Sources: [role_datasource.dart](packages/zuraffa_permissions/lib/src/data/datasources/role/role_datasource.dart#L1-L13)

| Repository Interface | Concrete Implementation | Backing Datasource Contract | Default Datasource Adapter | Supported CRUD Methods |
| :--- | :--- | :--- | :--- | :--- |
| `PermissionRepository` | `DataPermissionRepository` | `PermissionDataSource` | `InMemoryPermissionDataSource` | `get`, `getList`, `create` |
| `RoleRepository` | `DataRoleRepository` | `RoleDataSource` | `InMemoryRoleDataSource` | `get`, `getList`, `create` |
| `UserPermissionRepository` | `DataUserPermissionRepository` | `UserPermissionDataSource` | `InMemoryUserPermissionDataSource` | `get`, `getList`, `create`, `delete` |
| `UserRoleRepository` | `DataUserRoleRepository` | `UserRoleDataSource` | `InMemoryUserRoleDataSource` | `get`, `getList`, `create`, `delete` |
| `RolePermissionRepository` | `DataRolePermissionRepository` | `RolePermissionDataSource` | `InMemoryRolePermissionDataSource` | `get`, `getList`, `create`, `delete` |
| `PermissionScopeRepository` | `DataPermissionScopeRepository` | `PermissionScopeDataSource` | `PermissionScopeRemoteDataSource` | `get`, `getList`, `create` |

Sources: [permission_repository.dart](packages/zuraffa_permissions/lib/src/domain/repositories/permission_repository.dart#L8-L12)
Sources: [role_repository.dart](packages/zuraffa_permissions/lib/src/domain/repositories/role_repository.dart#L8-L12)
Sources: [user_permission_repository.dart](packages/zuraffa_permissions/lib/src/domain/repositories/user_permission_repository.dart#L8-L13)
Sources: [user_role_repository.dart](packages/zuraffa_permissions/lib/src/domain/repositories/user_role_repository.dart#L8-L13)
Sources: [role_permission_repository.dart](packages/zuraffa_permissions/lib/src/domain/repositories/role_permission_repository.dart#L8-L13)
Sources: [permission_scope_repository.dart](packages/zuraffa_permissions/lib/src/domain/repositories/permission_scope_repository.dart#L8-L14)

## Access-Control and Management Use Cases
Business operations in the RBAC layer are encapsulated in ten `UseCase<Output, Input>` subclasses under `lib/src/domain/usecases/`. Eight of these are thin, single-repository CRUD use cases generated by `zfa` (`CreatePermissionUseCase`, `CreateRoleUseCase`, `GrantPermissionToRoleUseCase`, `GrantPermissionToUserUseCase`, `RevokePermissionFromUserUseCase`, `AssignRoleToUserUseCase`, `RemoveRoleFromUserUseCase`, plus the three `PermissionScope` use cases), each of which checks `cancelToken?.throwIfCancelled()` before delegating to its repository. The remaining two—`CheckPermissionUseCase` and `ListUserPermissionsUseCase` under `usecases/access_control/`—implement the core RBAC resolution algorithms across multiple repositories.
Sources: [usecases/index.dart](packages/zuraffa_permissions/lib/src/di/usecases/index.dart#L17-L30)
Sources: [create_permission_usecase.dart](packages/zuraffa_permissions/lib/src/domain/usecases/permission/create_permission_usecase.dart#L8-L21)

### Boolean Access Check: `CheckPermissionUseCase`
`CheckPermissionUseCase` extends `UseCase<bool, CheckPermissionParams>`, where `CheckPermissionParams` carries `(userId, permissionId)`. It evaluates authorization in two sequential phases with short-circuit evaluation: first, it queries `UserPermissionRepository.getList` for a direct grant matching both `userId` and `permissionId` and immediately returns `true` if any record exists (`directGrants.isNotEmpty`). If no direct grant is found, it fetches all `UserRole` assignments for `userId` and iterates over each assigned `roleId`, querying `RolePermissionRepository.getList` for `(roleId, permissionId)`. If any role membership matches, it returns `true`; otherwise, it returns `false`. As documented in the source comment, this performs $O(R)$ repository calls where $R$ is the number of roles assigned to the user—a constant-time operation on the default in-memory store and easily replaceable with a batch query if backed by a remote database.
Sources: [check_permission_usecase.dart](packages/zuraffa_permissions/lib/src/domain/usecases/access_control/check_permission_usecase.dart#L10-L69)

### Effective Permission Enumeration: `ListUserPermissionsUseCase`
`ListUserPermissionsUseCase` extends `UseCase<List<Permission>, ListUserPermissionsParams>` and resolves the complete set of resolved `Permission` objects held by a user (`userId`) from both direct grants and role-inherited grants. It accumulates candidate `permissionId` strings into a Dart `Set<String>` (`permissionIds`) to automatically deduplicate permissions that a user holds both directly and via one or more roles. After collecting IDs from `UserPermissionRepository` and iterating through the user's `UserRole` assignments to collect IDs from `RolePermissionRepository`, it resolves each unique `permissionId` into a full `Permission` entity via `PermissionRepository.get`.
Sources: [list_user_permissions_usecase.dart](packages/zuraffa_permissions/lib/src/domain/usecases/access_control/list_user_permissions_usecase.dart#L12-L69)

The following flowchart contrasts the decision paths of `CheckPermissionUseCase` (boolean short-circuit) and `ListUserPermissionsUseCase` (set-based aggregation and entity hydration):

```mermaid
flowchart TD
    Start([Execute with userId & permissionId / userId]) --> DirectQuery["Query UserPermissionRepository.getList"]
    DirectQuery --> CheckBranch{Use Case Type?}

    CheckBranch -->|CheckPermissionUseCase| HasDirect{"Direct grant exists?"}
    HasDirect -->|Yes| ReturnTrue([Return true])
    HasDirect -->|No| FetchRoles1["Fetch UserRole list for userId"]
    FetchRoles1 --> LoopRoles1{"Any role has RolePermission?"}
    LoopRoles1 -->|Yes| ReturnTrue
    LoopRoles1 -->|No| ReturnFalse([Return false])

    CheckBranch -->|ListUserPermissionsUseCase| AddDirect["Add direct permissionIds to Set"]
    AddDirect --> FetchRoles2["Fetch UserRole list for userId"]
    FetchRoles2 --> LoopRoles2["For each role, add RolePermission IDs to Set"]
    LoopRoles2 --> Hydrate["Resolve each unique ID via PermissionRepository.get"]
    Hydrate --> ReturnList([Return List of Permission])
```

Sources: [check_permission_usecase.dart](packages/zuraffa_permissions/lib/src/domain/usecases/access_control/check_permission_usecase.dart#L36-L68)
Sources: [list_user_permissions_usecase.dart](packages/zuraffa_permissions/lib/src/domain/usecases/access_control/list_user_permissions_usecase.dart#L37-L68)

## Dependency Injection Wiring and Runtime Integration
All RBAC datasources, repositories, and use cases are registered onto `GetIt` through generated `*_di.dart` files in `lib/src/di/`. `setupDependencies(GetIt getIt)` in `di/index.dart` sequentially invokes `registerAllDataSources(getIt)`, `registerPermissionRepositories(getIt)`, and `registerAllUseCases(getIt)`. Application entry points invoke `registerPermissionDependencies(getIt)` from `permission_service.dart`, which registers the device-facing `PermissionPort` and `PermissionScopeRegistry`, wires `DataPermissionScopeRepository`, and calls `setupDependencies(getIt)` to complete the RBAC stack registration. Full details on the service locator lifecycle are covered in [Dependency Injection: GetIt, Generated Service Locator, and Use-Case Wiring](14-dependency-injection-getit-generated-service-locator-and-use-case-wiring).
Sources: [index.dart](packages/zuraffa_permissions/lib/src/di/index.dart#L12-L18)
Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L120-L152)

Because all RBAC use cases and entities are exported from `package:zuraffa_permissions/zuraffa_permissions.dart`, consuming applications can resolve any use case directly from `GetIt` after calling `registerPermissionDependencies(getIt)`:

```dart
import 'package:zuraffa/zuraffa.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

void main() {
  final getIt = GetIt.instance;
  registerPermissionDependencies(getIt);

  // Resolve RBAC use cases from GetIt
  final createPermission = getIt<CreatePermissionUseCase>();
  final createRole = getIt<CreateRoleUseCase>();
  final grantToRole = getIt<GrantPermissionToRoleUseCase>();
  final assignRole = getIt<AssignRoleToUserUseCase>();
  final checkPermission = getIt<CheckPermissionUseCase>();
  final listUserPermissions = getIt<ListUserPermissionsUseCase>();
}
```

Sources: [zuraffa_permissions.dart](packages/zuraffa_permissions/lib/zuraffa_permissions.dart#L34-L54)
Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L127-L152)

To extend your understanding of how the RBAC layer interacts with the rest of the platform, continue with [Zorphy Code Generation: Entities, Serialization, and Build Pipeline](18-zorphy-code-generation-entities-serialization-and-build-pipeline) for the metaprogramming mechanics behind the entities, or revisit [Test Strategy: In-Memory Doubles, Widget Tests, and Device Integration Tests](23-test-strategy-in-memory-doubles-widget-tests-and-device-integration-tests) to see how `InMemoryPermissionStore` isolates test suites.