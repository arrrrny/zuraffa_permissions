This page maps how the `zuraffa_permissions` monorepo proves itself correct without a real operating system in the loop most of the time. The strategy is deliberately layered: pure-Dart unit tests exercise the port contract and state machine, a method-channel suite proves the wire bridge, source-level suites pin native behavior, widget tests drive the real example app, and a small device-integration suite provides the on-device ground truth that CI cannot. Understanding which layer owns which guarantee is the key to adding tests that land in the right place. The through-line across every layer is a single, disciplined rule: **there is no mocking library** — every double is hand-rolled, and the production in-memory adapter doubles as the canonical test fake.

## The Five Test Layers

The suite is best understood as a stack where each layer answers a question the layer below cannot. Pure-Dart tests ask "does the contract behave?", the channel suite asks "does the wire round-trip?", source-level suites ask "does the native code obey its pinned rules?", widget tests ask "does the real app wire together?", and device tests ask "does a real OS answer?". Because nothing in the Dart tests branches on `Platform.is*`, the whole stack runs on a single Linux lane in CI, and only the device layer needs a physical machine.

```mermaid
graph TD
    subgraph CI["Runs in CI (ubuntu, headless)"]
        L1["Layer 1 · Pure-Dart unit<br/>dart test<br/>permission / taxonomy / migration"]
        L2["Layer 2 · Method-channel<br/>flutter test<br/>TestDefaultBinaryMessenger seam"]
        L3["Layer 3 · Source-level native<br/>flutter test<br/>SPM layout + macOS parity"]
        L4["Layer 4 · Widget<br/>flutter test<br/>real PermissionApp + InMemory adapter"]
    end
    subgraph DEV["Runs on a device / simulator only"]
        L5["Layer 5 · Integration<br/>integration_test<br/>real OS round-trip"]
    end
    L1 --> L2 --> L3 --> L4
    L4 -. "device evidence CI cannot produce" .-> L5
```

The table below is the map an intermediate developer needs before writing a new test — it names the runner, the location, and the guarantee each layer is responsible for.

| Layer | Runner | Location | Guarantee it owns |
| ----- | ------ | -------- | ----------------- |
| Pure-Dart unit | `dart test` | `packages/zuraffa_permissions/test/` | Port contract, registry, in-memory state machine, RBAC use cases |
| Method-channel | `flutter test` | `packages/zuraffa_permissions_platform_interface/test/` | Wire vocabulary, fallback semantics, channel client, wire→enum bridge |
| Source-level native | `flutter test` | `packages/zuraffa_permissions_ios/test/`, `_macos/test/` | SPM structural contract, macOS silent-deny parity |
| Widget | `flutter test` | `packages/zuraffa_permissions/example/test/` | Real app boots, every scope exercisable, transitions render |
| Device integration | `integration_test` | `packages/zuraffa_permissions/example/integration_test/` | Native plugin is live; real prompt resolves |

Sources: [test.yml](.github/workflows/test.yml#L6-L15), [tdd-profile.md](.specify/memory/tdd-profile.md#L86-L105), [dart_test.yaml](packages/zuraffa_permissions_platform_interface/dart_test.yaml#L1-L9)

## In-Memory Doubles: the Only Double Pattern

The repository made a firm architectural decision to reject mocking frameworks — `mocktail` was removed as an unused dependency — and to standardize on hand-rolled in-memory fakes. The canonical fake is not even test-only code: `InMemoryPermissionAdapter` is a **production** pure-Dart `PermissionPort` that ships as the default adapter (FR-006) and is reused verbatim as the test double. It exposes setup seams (`grant`, `deny`, `permanentlyDeny`, `setStatus`, `setPromptOutcome`, `settingsLaunchable`) that let a test script exactly what a platform prompt would return, then asserts the resulting state machine transitions.

The state machine it models is the contract under test: every scope starts `undetermined`; a `request` on an undetermined scope resolves the prepared prompt outcome (defaulting to `granted`); a `permanentlyDenied` scope never re-prompts; and an already-decided scope returns its status unchanged. These are the exact behaviors the unit suite pins, each group tagged with the functional requirement it traces to.

```mermaid
stateDiagram-v2
    [*] --> undetermined
    undetermined --> granted: request + prepared outcome (default granted)
    undetermined --> denied: request + prepared denied
    undetermined --> permanentlyDenied: permanentlyDeny()
    undetermined --> limited: setStatus(limited)
    undetermined --> restricted: setStatus(restricted)
    granted --> granted: request (idempotent)
    denied --> denied: request (idempotent)
    permanentlyDenied --> permanentlyDenied: request (never re-prompts, FR-005)
```

A second in-memory family backs the RBAC migration tests: `InMemoryPermissionStore` plus `InMemoryPermissionDataSource`, `InMemoryRoleDataSource`, and their siblings are composed into real `Data*Repository` instances, which are then wired into real use cases. This means the migration suite exercises the actual repository and use-case code paths — not stubs of them — with only the persistence tail swapped for memory. Dependency injection in these tests always uses a fresh container via `getItForTest()`, because `registerLazySingleton` rejects re-registration on a shared `GetIt`.

Sources: [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L15-L80), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L122-L237), [zuraffa_migration_test.dart](packages/zuraffa_permissions/test/zuraffa_migration_test.dart#L92-L168), [tdd-profile.md](.specify/memory/tdd-profile.md#L41-L51)

## The Method-Channel Seam

The platform-interface suite proves the wire bridge without a real platform by mocking the channel through Flutter's canonical `TestDefaultBinaryMessengerBinding` seam rather than a mocking library. The hand-rolled `_ScriptedPermissionsPlatform` extends the real `ZuraffaPermissionsPlatform` base and returns scripted reply maps; tests register it through the genuine token-verified `instance` setter, so the registration path itself is under test. A `tearDown` restores the shipped default instance and clears the mock handler so instance-mutating tests never leak into their siblings.

The suite's assertions cover the full wire contract: the six stable wire strings, the safe fallback semantics (everything `undetermined`, `openSettings` returns `false`), the channel client's method/argument shapes, and the adapter's wire-to-enum bridge — including the resilience guarantees that a `null` reply degrades to an empty map and an unknown future status degrades to `undetermined` rather than crashing an older app. The constructor-supplied `platform:` override is proven to win over the registered instance, which is the seam the federated packages rely on.

| Wire behavior | Test id | Guarantee |
| ------------- | ------- | --------- |
| Six stable wire strings | U1 | Vocabulary is exactly `granted/denied/permanentlyDenied/undetermined/restricted/limited` |
| Null reply normalization | U9 | A null platform reply becomes an empty map, never a throw |
| Non-string codec reply | U10 | `Map<Object?,Object?>` is stringified onto `Map<String,String>` |
| Unknown future status | U13 | An unrecognized wire value degrades to `undetermined` |
| Injected platform wins | U16 | A constructor `platform:` overrides the registered instance |

Sources: [method_channel_port_test.dart](packages/zuraffa_permissions_platform_interface/test/method_channel_port_test.dart#L1-L62), [method_channel_port_test.dart](packages/zuraffa_permissions_platform_interface/test/method_channel_port_test.dart#L184-L421)

## Widget Tests: Driving the Real App

The example package's widget suite is where the "does it actually wire together?" question is answered. Every test drives the real `PermissionApp` root through the real `PermissionService` public API; the simulator tab's port is the package's own `InMemoryPermissionAdapter`, so the entire stack runs headless with no native dependency. The suite uses a large physical surface (`Size(1200, 3000)`) so the full matrix, exerciser, and log are on-screen, and it locates widgets by stable `ValueKey`s (for example `matrix-cell-$scope-${status.name}` and `request-${scope.id}`) rather than by fragile text matching.

The acceptance tests are end-to-end in the truest sense the widget layer allows: they boot the app, tap a status cell, tap Request, and then assert both the rendered status chip **and** the adapter's recorded state — proving the UI and the port agree. The permanently-denied path is proven to route to Open Settings without re-prompting, and the flow log is asserted to record each `from → to` transition. A separate `widget_test.dart` is the inherited characterization baseline that simply confirms the app renders and resolves all eleven built-in scopes from `GetIt`.

```mermaid
sequenceDiagram
    participant T as WidgetTester
    participant App as PermissionApp
    participant Svc as PermissionService
    participant Port as InMemoryPermissionAdapter
    T->>App: pumpWidget(PermissionApp(matrixService: service))
    T->>App: tap cell(scope, denied)
    T->>App: tap request-scope
    App->>Svc: request(scope)
    Svc->>Port: request(scope)
    Port-->>Svc: PermissionRequestResult(denied)
    Svc-->>App: result
    T->>App: expect status-chip shows denied
    T->>Port: expect check(scope) == denied
```

Sources: [outcome_matrix_test.dart](packages/zuraffa_permissions/example/test/outcome_matrix_test.dart#L8-L94), [outcome_matrix_test.dart](packages/zuraffa_permissions/example/test/outcome_matrix_test.dart#L292-L368), [widget_test.dart](packages/zuraffa_permissions/example/test/widget_test.dart#L1-L18)

## Device Integration Tests: the Real-OS Layer

The `integration_test/` suite is the only place a real operating system answers, and it is intentionally kept out of CI because it needs a device or simulator. It is split by risk. The non-blocking `permission_test.dart` proves the federated native plugin is actually registered and the method channel round-trips by checking `biometrics` — a scope that is determinable on every real OS and therefore never `undetermined` when the native plugin answers — and by exercising `camera`, `locationWhenInUse`, `storage`, and `openSettings` without popping a dialog. The interactive `location_request_test.dart` is a focused, physical-iPhone-only test that calls `request('locationWhenInUse')`, blocks on the system prompt, and asserts the resolved status is non-`undetermined` — the signal that a real grant flow actually round-tripped.

| Integration test | Blocking? | Device | What it proves |
| ---------------- | --------- | ------ | -------------- |
| `permission_test.dart` | No (dialog-free) | macOS / Android / iOS sim | Native plugin live; channel round-trips; `check`/`request`/`openSettings` plumbed |
| `location_request_test.dart` | Yes (system prompt) | Physical iPhone | A real location grant engages the OS dialog and resolves non-`undetermined` |

The split matters: CI runs the dialog-free `check` path so it stays green and unattended, while the interactive grant is reserved for a human on real hardware. The device suite is the on-device evidence the widget layer explicitly cannot produce, and the spec-007 verification record names it as the owner of AC-001's device half.

Sources: [permission_test.dart](packages/zuraffa_permissions/example/integration_test/permission_test.dart#L7-L65), [location_request_test.dart](packages/zuraffa_permissions/example/integration_test/location_request_test.dart#L7-L55), [verification.md](specs/007-example-app-outcome-matrix/tdd/verification.md#L124-L128)

## Source-Level Native Contract Tests

Two suites pin native behavior by reading source files rather than executing Swift — a pragmatic reach forced by the shared CI host having no macOS test harness. The iOS `swift_package_manager_test.dart` asserts the SPM structural contract (the `Package.swift` manifest sits where the Flutter tool probes, native sources live in the SPM layout, the legacy `Classes/` directory is gone, and the podspec still builds the same sources). The macOS `macos_notification_parity_test.dart` slices individual `private func` bodies out of the plugin source and asserts the silent-deny rules — notification check goes through `UNUserNotificationCenter`, denied never collapses into undetermined, and unsupported scopes deny without prompting. This source-reading technique is examined in depth in [Parity Testing Native Behavior at the Source Level](22-parity-testing-native-behavior-at-the-source-level); here it is enough to note that it is a distinct test layer with its own runner invocation.

Sources: [swift_package_manager_test.dart](packages/zuraffa_permissions_ios/test/swift_package_manager_test.dart#L5-L57), [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L5-L36)

## How the Layers Run

CI expresses the strategy as three jobs. A `fleet-parity` job checks version and family constraints; a `member` matrix runs `dart test` for the pure-Dart package and `flutter test` for the four Flutter siblings; and an `example` job runs the headless widget suite. Two guards are worth knowing: test concurrency is capped at 2 as a shared-host courtesy, and the Android member has no `test/` directory yet, so the job deliberately skips testing and lets analyze plus the publish dry-run gate it rather than inventing filler tests. The `integration_test/` variants are excluded from CI by design.

| Job | Tool | Scope | Notes |
| --- | ---- | ----- | ----- |
| `fleet-parity` | shell | versions + family + README | `check_fleet_versions.sh` |
| `member` (matrix) | `dart` / `flutter` | 5 packages | concurrency 2; android skips test (no `test/`) |
| `example` | `flutter` | widget tests | headless; `integration_test/` excluded |

Local runs mirror CI through `scripts/local_ci.sh`, which parses the workflow at run time rather than duplicating it — the same steps execute locally, minus the Linux-specific and secret-dependent pieces it explicitly reports as unreproducible. The per-package `dart_test.yaml` sets `concurrency: 4` and a `30s` timeout for direct local runs. The conventions that keep every layer consistent are simple and enforced by imitation: test files are named `*_test.dart`, groups carry the `FR-XXX` tag so a test traces to `spec.md`, assertions use plain `expect` with built-in matchers, scope ids are named constants rather than bare string literals, and a fresh `GetIt` is built per test via `getItForTest()`.

Sources: [test.yml](.github/workflows/test.yml#L34-L137), [local_ci.sh](scripts/local_ci.sh#L1-L24), [dart_test.yaml](packages/zuraffa_permissions_platform_interface/dart_test.yaml#L1-L9), [tdd-profile.md](.specify/memory/tdd-profile.md#L32-L51)

## Where to Go Next

The test strategy is the "what and where"; the discipline that makes each test trustworthy is the "how it was proven." Continue to [Test-First Evidence: Cycle Logs, Mutation Testing, and Verification Records](24-test-first-evidence-cycle-logs-mutation-testing-and-verification-records) to see how red-green cycles and mutation runs validate that these tests actually bite. For the native source-reading technique in full, read [Parity Testing Native Behavior at the Source Level](22-parity-testing-native-behavior-at-the-source-level). To run the whole gate on your own machine before pushing, follow [Verifying Changes Locally Without GitHub Actions](8-verifying-changes-locally-without-github-actions), and for how the CI matrix fits into the broader pipeline see [CI Anatomy: Member Matrix, Dry Runs, and Override Stripping](27-ci-anatomy-member-matrix-dry-runs-and-override-stripping).