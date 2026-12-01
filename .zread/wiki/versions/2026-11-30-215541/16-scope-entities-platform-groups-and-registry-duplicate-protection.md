A permission request in this package is always a request for a **scope**, identified by a plain `String`. This page explains what a scope *is* as data, how scopes are grouped for presentation, and how the registry guarantees that no scope id can ever be silently shadowed by another. It is the data-model layer beneath the request flow, the status machine, and the native adapters — nothing here talks to a platform.

## What a PermissionScope Actually Is

`PermissionScope` is a Zorphy-generated entity with exactly four `String` fields: `id`, `name`, `description`, and `platformGroup`. The authoring file is a declaration only — an abstract class of getters annotated `@Zorphy(generateJson: true, generateCompareTo: true)` — and the concrete class with its constructor, `copyWith`, JSON, and comparison helpers lives in the sibling `.zorphy.dart` part file.

| Field | Type | Purpose | Example |
| --- | --- | --- | --- |
| `id` | `String` | The wire key. Everything (port, registry, native adapters, status maps) addresses a scope by this string. | `'camera'` |
| `name` | `String` | Human-readable label for UI. | `'camera'` |
| `description` | `String` | One-sentence rationale shown before prompting. The app decides when to show it. | `'Take photos and record video.'` |
| `platformGroup` | `String` | A free-form grouping tag used to cluster scopes in a settings-style list. | `'media'` |

Because the entity is generated, it arrives with `copyWith`, `copyWithField`, `toJson`, `fromJson`, field descriptors (`PermissionScopeFields`), a patch builder (`PermissionScopePatch`), and a `compareToPermissionScope` diff — none of which you write by hand. Note that all four fields are non-nullable `String` with no default, so a `PermissionScope` can never exist in a half-filled state.

Sources: [permission_scope.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission_scope/permission_scope.dart#L9-L16), [permission_scope.zorphy.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission_scope/permission_scope.zorphy.dart#L11-L43), [permission_scope.g.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission_scope/permission_scope.g.dart#L9-L26)

## The Eleven Built-ins and Their Groups

`BuiltInPermissionScopes` is an `abstract final class` of `static final` instances — a compile-time constant catalogue, not a mutable list. The eleven scopes are declared in a fixed order and then re-exposed as `all`, which is the exact sequence the registry loads.

```mermaid
graph TD
    A["BuiltInPermissionScopes.all<br/>(11 entries, fixed order)"] --> B["PermissionScopeRegistry._scopes<br/>Map&lt;String, PermissionScope&gt;"]
    B --> C["register(customScope)<br/>duplicate id ⇒ throw"]
    C --> B
    B --> D["lookup(id) → PermissionScope?"]
    B --> E["contains(id) → bool"]
    B --> F["all → unmodifiable Iterable"]
```

The `platformGroup` values partition the eleven scopes into seven presentation buckets. This is the whole of the grouping mechanism: a string tag, with no enum, no validation, and no behavioural effect.

| Group | Scopes |
| --- | --- |
| `media` | `camera`, `photos`, `microphone` |
| `location` | `locationWhenInUse`, `locationAlways` |
| `identity` | `biometrics`, `contacts` |
| `engagement` | `notifications` |
| `files` | `storage` |
| `productivity` | `calendar` |
| `privacy` | `tracking` |

Two consequences follow from `platformGroup` being an inert `String`. First, a custom scope may invent a brand-new group — the test suite registers `bluetoothScan` under `'connectivity'` and `nfc` under the same tag, and nothing rejects either. Second, a repository-wide search finds `platformGroup` referenced only in the entity, its generated parts, the built-in definitions, and tests; the Android, iOS, and macOS adapters key exclusively on `id`, so regrouping a scope never changes native behaviour.

Sources: [built_in_permission_scopes.dart](packages/zuraffa_permissions/lib/src/domain/entities/scopes/built_in_permission_scopes.dart#L5-L107), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L83-L99), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L263-L281)

## Registration Order Is Load Order

The registry constructor seeds itself from `BuiltInPermissionScopes.all` and then replays any `additional` iterable through the same guarded `register` path. Insertion order therefore determines iteration order of `registry.all`, which is what the example app renders as matrix rows and what `checkAll()` sweeps.

```dart
// Built-ins first, then customs — duplicates rejected mid-construction.
final registry = PermissionScopeRegistry(additional: [myBluetoothScope]);

// Or start from built-ins and add one at a time.
final other = PermissionScopeRegistry.withBuiltIns()..register(myBluetoothScope);
```

`PermissionScopeRegistry.withBuiltIns()` is a named factory that forwards to the default constructor, so both spellings produce an identical registry. `all` is wrapped in `List.unmodifiable`, so callers can iterate and map but cannot mutate the registry's contents through the returned iterable.

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L20-L55), [matrix_controller.dart](packages/zuraffa_permissions/example/lib/src/matrix_controller.dart#L66-L88)

## Duplicate Protection: One Id, One Scope

The duplicate guard is three lines of logic with a deliberate design intent: **a domain must not be able to silently shadow another domain's scope**. If two packages both register `'location'`, the second `register` call throws a `ZuraffaPlatformException` with code `'duplicate_scope'` instead of overwriting the first entry.

```mermaid
sequenceDiagram
    participant App
    participant Reg as PermissionScopeRegistry
    participant Map as _scopes
    App->>Reg: register(scope)
    Reg->>Map: containsKey(scope.id)?
    alt id already present
        Map-->>Reg: true
        Reg-->>App: throw ZuraffaPlatformException('duplicate_scope')
    else id is new
        Map-->>Reg: false
        Reg->>Map: _scopes[id] = scope
        Reg-->>App: (returns normally)
    end
```

The complementary guard sits one layer up, in `PermissionService.request`. Before delegating to the port, the service checks `registry.contains(scopeId)` and throws code `'unknown_scope'` if the id is absent. The two errors cover opposite mistakes: `duplicate_scope` catches two owners claiming one id, `unknown_scope` catches a typo in your own wiring. Both fail fast rather than letting a request appear to succeed against a scope nobody defined.

| Error code | Raised by | Trigger | What it protects |
| --- | --- | --- | --- |
| `duplicate_scope` | `PermissionScopeRegistry.register` | An id is already in the map | Prevents silent shadowing between packages |
| `unknown_scope` | `PermissionService.request` | The id is not in the registry | Prevents typo-driven no-op requests |

Note the asymmetry: `check` does **not** validate the id, only `request` does. A `check` on an unregistered id simply delegates to the port, which reports `undetermined` for anything it has no state for.

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L35-L46), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L77-L90), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L101-L118), [spec.md](specs/001-permission-port/spec.md#L15-L16)

## How the Registry Reaches the Rest of the App

The registry is a first-class dependency, not a global. `PermissionService` takes one in its constructor (defaulting to `withBuiltIns()`), exposes it read-only through `scopes`, and `registerPermissionDependencies` binds it onto GetIt as a lazy singleton so the service, the use cases, and your own widgets all resolve the same instance.

```dart
final getIt = GetIt.instance;
registerPermissionDependencies(getIt, registry: myRegistry);

final permissions = getIt<PermissionService>();
permissions.scopes; // built-ins + customs, registration order
```

The package's public barrel exports the entity, the built-in catalogue, and the service (which is where `PermissionScopeRegistry` lives), so a single `import 'package:zuraffa_permissions/zuraffa_permissions.dart';` gives you the whole scope surface.

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L66-L97), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L120-L152), [zuraffa_permissions.dart](packages/zuraffa_permissions/lib/zuraffa_permissions.dart#L28-L33)

## Where to Go Next

Scopes are the input to everything else. To see how a scope id travels from `request()` through the outcome state machine, read [Checking and Requesting a Scope: the Full Outcome Flow](3-checking-and-requesting-a-scope-the-full-outcome-flow). For the full catalogue of built-ins plus a walkthrough of registering your own, see [The Eleven Built-in Scopes and Registering Custom Ones](4-the-eleven-built-in-scopes-and-registering-custom-ones). To understand why the entity carries no platform types at all, continue with [Ports and Adapters: Why the Contract Is Technology-Agnostic](11-ports-and-adapters-why-the-contract-is-technology-agnostic), and for how these generated files come to exist, see [Zorphy Code Generation: Entities, Serialization, and Build Pipeline](18-zorphy-code-generation-entities-serialization-and-build-pipeline).