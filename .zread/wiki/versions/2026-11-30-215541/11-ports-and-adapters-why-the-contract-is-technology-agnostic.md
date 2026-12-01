This page examines one architectural decision and follows it to its consequences: `zuraffa_permissions` defines permission checking as an abstract Dart interface (`PermissionPort`) that mentions no platform, no channel, and no SDK, then supplies two interchangeable implementations — a pure-Dart state machine and a MethodChannel bridge. The scope here is the *shape* of that boundary and the compile-time rules that keep it honest. How the platform package registers itself at startup is covered in [Federated Registration: From registerWith() to the Default Port](12-federated-registration-from-registerwith-to-the-default-port); the channel's byte-level protocol in [The Wire Protocol: Platform Interface, MethodChannel, and Status Bridging](13-the-wire-protocol-platform-interface-methodchannel-and-status-bridging).

## The contract, stated exactly

The port is twenty-five lines long and contains three method signatures. `check(String scope)` returns a `Future<PermissionStatus>` without prompting; `request(String scope)` returns a `Future<PermissionRequestResult>` and may prompt; `openSettings()` returns a `Future<bool>` for whether settings could be launched. There is no fourth method, no platform token, no `Platform.isAndroid`, and no channel name anywhere in the file. The doc comment names the reason directly: consumers program against this port, platform adapters implement it, and the default implementation is a pure-Dart state machine so the whole package tests without a platform.

Sources: [permission_port.dart](packages/zuraffa_permissions/lib/src/domain/permission/permission_port.dart#L1-L25)

Two of the three types in those signatures are generated entities, and both are technology-free by construction. `PermissionStatus` is a six-value enum with no platform-specific members. `PermissionRequestResult` carries exactly three fields — `scope`, `status`, `requestedAt` (epoch milliseconds as an `int`) — which means the port's return type commits to nothing about *how* a status was obtained, only that it was obtained at a time.

Sources: [permission_status.dart](packages/zuraffa_permissions/lib/src/domain/entities/enums/permission_status.dart#L4-L11), [permission_request_result.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission_request_result/permission_request_result.dart#L10-L16)

The strongest evidence that this is a real constraint rather than an aspiration is the dependency manifest of the package that owns the port. `zuraffa_permissions` declares three dependencies — `json_annotation`, `zorphy_annotation`, `zuraffa` — and its environment block names only a Dart SDK constraint. There is no `flutter` SDK dependency. The package cannot import `dart:ui`, cannot touch `MethodChannel`, and cannot call `Platform.isIOS`, because none of those are reachable from its dependency graph. Technology-agnosticism here is enforced by pub, not by discipline.

Sources: [pubspec.yaml](packages/zuraffa_permissions/pubspec.yaml#L6-L12)

## Two contracts, not one

A common misreading of federated Flutter plugins is that there is a single platform contract. Here there are two, at different altitudes, and the distinction is the whole design. The **port** is the app-facing contract: typed, single-scope, async, defined in the pure-Dart package. The **platform interface** is the transport-facing contract: string-keyed, batch-shaped, defined in a package that is allowed to depend on Flutter. `MethodChannelPermissionAdapter` is the only thing that knows both.

Before the diagram, the prerequisite: arrows below are compile-time `depends on` relationships read from the pubspecs, not runtime calls. The direction is the point — every arrow points toward the pure-Dart package, and nothing points outward from it.

```mermaid
flowchart BT
    App["App / feature code"]
    Core["zuraffa_permissions<br/>PermissionPort + entities + in-memory adapter<br/>(no Flutter dependency)"]
    PI["zuraffa_permissions_platform_interface<br/>wire strings + MethodChannel + bridge"]
    And["zuraffa_permissions_android"]
    Ios["zuraffa_permissions_ios"]
    Mac["zuraffa_permissions_macos"]

    PI -->|"typed contract"| Core
    And --> PI
    And --> Core
    Ios --> PI
    Ios --> Core
    Mac --> PI
    Mac --> Core
    App --> Core
    App -.->|"optional: real OS behaviour"| And
```

Sources: [pubspec.yaml](packages/zuraffa_permissions_platform_interface/pubspec.yaml#L13-L17), [pubspec.yaml](packages/zuraffa_permissions_android/pubspec.yaml#L21-L25), [pubspec.yaml](packages/zuraffa_permissions_ios/pubspec.yaml#L20-L24), [pubspec.yaml](packages/zuraffa_permissions_macos/pubspec.yaml#L20-L24)

The dependency inversion is deliberate and documented in the repository's own engineering notes: the contract types intentionally live in the pure-Dart main package rather than in `platform_interface`, and `platform_interface` depends *down* on the main package for them, which is what keeps the graph acyclic. Had `PermissionPort` been declared in `platform_interface`, the app-facing package would have inherited a Flutter dependency transitively and the `dart test` baseline would have been lost.

Sources: [tdd-profile.md](.specify/memory/tdd-profile.md#L92-L101)

The two contracts differ along every dimension that matters for substitutability. The table makes the boundary concrete.

| Dimension | `PermissionPort` (app-facing) | `ZuraffaPermissionsPlatform` (transport-facing) |
| --- | --- | --- |
| Declared in | `zuraffa_permissions` (pure Dart) | `zuraffa_permissions_platform_interface` (Flutter) |
| Vocabulary | typed `PermissionStatus` enum | stable wire strings (`'granted'`, `'limited'`, …) |
| Cardinality | one scope per call | `List<String>` in, `Map<String,String>` out |
| Unknown input | not representable | degrades to `undetermined` |
| Implemented by | in-memory adapter, MethodChannel bridge | MethodChannel client, native plugins, test doubles |
| Registration | constructor injection or DI | token-verified `instance` setter |

Sources: [permission_port.dart](packages/zuraffa_permissions/lib/src/domain/permission/permission_port.dart#L10-L24), [permission_platform_interface.dart](packages/zuraffa_permissions_platform_interface/lib/src/permission_platform_interface.dart#L5-L54)

## The same port, two substrates

The payoff of the boundary is a substitution property: because `PermissionService` holds a `PermissionPort` and nothing narrower, the identical service code runs against an in-memory map or against the operating system. The in-memory adapter implements the port with a `Map<String, PermissionStatus>` plus a `Map<String, PermissionStatus>` of prepared prompt outcomes, exposing `grant`/`deny`/`permanentlyDeny`/`setPromptOutcome` as setup seams. None of those seams appear on the port, so no consumer can accidentally depend on them.

Sources: [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L15-L44)

The MethodChannel adapter implements the same three methods by delegating to a `ZuraffaPermissionsPlatform` instance, wrapping the single scope in a list, and mapping the returned wire string onto the enum. Its `_toStatus` switch has a `default` branch returning `undetermined`, so a native SDK that grows a seventh status cannot crash an older app — the adapter absorbs the version skew at exactly one place.

Sources: [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L19-L61)

```mermaid
flowchart LR
    subgraph Compile["Compile time: one abstract type"]
        Port["PermissionPort<br/>check / request / openSettings"]
    end
    subgraph Runtime["Runtime: one implementation is bound"]
        Mem["InMemoryPermissionAdapter<br/>Map&lt;String,PermissionStatus&gt;"]
        Bridge["MethodChannelPermissionAdapter<br/>wire → enum"]
    end
    Svc["PermissionService<br/>registry guard + delegation"]

    Svc -->|"holds"| Port
    Port -.->|"bound in tests / simulators"| Mem
    Port -.->|"bound when a platform package loads"| Bridge
    Bridge --> Plat["ZuraffaPermissionsPlatform.instance"]
    Plat --> Native["Kotlin / Swift plugin"]
```

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L66-L97), [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L15-L16), [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L19-L25)

The example app is the clearest demonstration that this is one API and not two. Its simulator tab and its live tab both accept a `PermissionService`; only the adapter behind the port differs, which is what lets the simulator force combinations a real OS would never hand you while the live tab exercises the actual prompt flow.

Sources: [outcome_matrix_screen.dart](packages/zuraffa_permissions/example/lib/src/outcome_matrix_screen.dart#L13-L23), [main.dart](packages/zuraffa_permissions/example/lib/main.dart#L9-L26)

## What the port deliberately refuses to express

A technology-agnostic contract stays small by excluding things that are irreducibly platform-shaped. The exclusions are recorded in the feature specification rather than left implicit, and each one has a home elsewhere in the system.

| Excluded from the port | Reason | Where it lives instead |
| --- | --- | --- |
| Batch check/request | v1 contract is single-scope per call; sequential calls cover the flows | `ZuraffaPermissionsPlatform` accepts lists; the bridge unwraps one scope |
| Rationale UI | the scope carries a description string; the app decides what to render | `PermissionScope.description` |
| Permanent-denial detection heuristics | OS-specific (Android rationale flag, iOS request-count) | the native plugins |
| Channel name and codecs | transport detail | `MethodChannelZuraffaPermissions` |
| Scope capability negotiation | no platform can be queried through the port | not modelled in v1 |

Sources: [spec.md](specs/001-permission-port/spec.md#L22-L26), [permission_platform_interface.dart](packages/zuraffa_permissions_platform_interface/lib/src/permission_platform_interface.dart#L18-L23), [permission_scope.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission_scope/permission_scope.dart#L10-L16)

One exclusion is worth dwelling on because it looks like a leak but is not: `openSettings()` returns a `bool` for *whether settings could be launched*, not a guarantee that the user changed anything. That is the most a technology-agnostic contract can honestly say — the round trip is one-way, and the caller must re-`check` afterwards. The in-memory adapter models this with a settable `settingsLaunchable` flag, which is precisely the shape of the real uncertainty.

Sources: [permission_port.dart](packages/zuraffa_permissions/lib/src/domain/permission/permission_port.dart#L21-L23), [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L22-L23)

## How the boundary is pinned

Two properties keep the abstraction from rotting, and both are executable. First, the pure-Dart suite runs the port contract, the registry, the service, and the in-memory state machine with no platform present at all — CI even selects a different toolchain for this member (`dart`) than for the four Flutter members (`flutter`), so a stray Flutter import would fail the job rather than pass silently.

Sources: [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L22-L24), [test.yml](.github/workflows/test.yml#L48-L59)

Second, the bridge is tested against a hand-rolled scripted platform rather than a real device, injected through the constructor seam the adapter exposes for exactly this purpose. The suite pins all six wire strings, the default fallback's `undetermined`/`false` semantics, the unknown-value degradation, and the precedence rule that a constructor-supplied platform beats the registered instance. Because the double implements `ZuraffaPermissionsPlatform`, the test exercises the real transport contract without a channel.

Sources: [method_channel_port_test.dart](packages/zuraffa_permissions_platform_interface/test/method_channel_port_test.dart#L22-L48), [method_channel_port_test.dart](packages/zuraffa_permissions_platform_interface/test/method_channel_port_test.dart#L389-L421)

A third test guards the vocabulary itself. `taxonomy_parity_test.dart` records the status sets that real adopting apps map on iOS/Android and macOS, then asserts every one of them is expressible as a `PermissionStatus`, that all six values round-trip through `check`, and that `PermissionRequestResult` can carry each. This is the mechanism that answers "is the contract actually wide enough?" with a test rather than an opinion — and it is how a new platform status enters the enum deliberately instead of by accident.

Sources: [taxonomy_parity_test.dart](packages/zuraffa_permissions/test/taxonomy_parity_test.dart#L18-L56), [taxonomy_parity_test.dart](packages/zuraffa_permissions/test/taxonomy_parity_test.dart#L75-L95)

Finally, the substitution property is asserted directly: a test installs a distinguishable port through the platform factory and checks that DI resolves *that* instance (`identical`) rather than the in-memory default, and a sibling test confirms an explicitly injected port still wins over the factory. The abstraction is verified by proving the seam is the one actually used.

Sources: [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L321-L361), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L363-L370)

## Where to go next

The port is only half the story; the other half is how a native package makes itself the default without the app changing code — that is [Federated Registration: From registerWith() to the Default Port](12-federated-registration-from-registerwith-to-the-default-port). To see what the bridge actually puts on the wire, including the batch protocol and the string normalization step, continue to [The Wire Protocol: Platform Interface, MethodChannel, and Status Bridging](13-the-wire-protocol-platform-interface-methodchannel-and-status-bridging). For the container that binds `PermissionPort` to `PermissionService` and the use cases, read [Dependency Injection: GetIt, Generated Service Locator, and Use-Case Wiring](14-dependency-injection-getit-generated-service-locator-and-use-case-wiring). If you want the state machine behind `request` in detail — including the permanently-denied no-reprompt rule — that is [Status Taxonomy and the Request State Machine](15-status-taxonomy-and-the-request-state-machine). And for how each native side satisfies this contract in practice, start with [Android Adapter: Manifest Mapping, Batch Requests, and Permanent-Denial Detection](19-android-adapter-manifest-mapping-batch-requests-and-permanent-denial-detection).