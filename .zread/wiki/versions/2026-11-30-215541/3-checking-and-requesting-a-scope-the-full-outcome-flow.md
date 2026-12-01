Every permission interaction in this package reduces to **three verbs** exposed on a single object, `PermissionService`: `check` (look without asking), `request` (ask, but only when asking makes sense), and `openSettings` (hand the user to the OS when the app can no longer ask). This page walks that full outcome flow end to end — what each call returns, how `request` decides whether to prompt, what the six statuses mean in practice, and how a `permanentlyDenied` verdict routes to the settings page. It is written for developers who have just installed the package and want to reason correctly about every branch before they write their first `if`.

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L58-L97), [permission_port.dart](packages/zuraffa_permissions/lib/src/domain/permission/permission_port.dart#L1-L22)

## The Three Calls and What They Give You Back
The app-facing surface is deliberately tiny. `PermissionService` holds a `port` (the platform adapter, or the pure-Dart in-memory default) and a `registry` (the known scopes), and forwards each verb to the port after a guard. The table below is the complete contract you will use in application code; everything else in the package exists to make these three calls resolve correctly on a real device.

| Call | Prompts the user? | Returns | Use it when |
| --- | --- | --- | --- |
| `check(scopeId)` | Never | `Future<PermissionStatus>` | You need the current state to decide UI, with no side effects |
| `request(scopeId)` | Only if the scope is `undetermined` | `Future<PermissionRequestResult>` | The user just performed an action that needs the capability |
| `openSettings()` | N/A (leaves the app) | `Future<bool>` — whether settings could launch | The status is `permanentlyDenied` and you must route the user |

The critical asymmetry is that **`check` returns a bare status while `request` returns a result object**. `check` is a pure read; `request` is a read that may mutate state, so it wraps the outcome with the scope id and a timestamp. Note also that `request` throws a typed `unknown_scope` error for an unregistered id, whereas `check` simply forwards to the port — so a typo in your scope wiring fails fast at the request site rather than silently "succeeding".

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L77-L93), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L239-L261)

## Step 1 — `check`: Look Without Asking
`check` is the safe, side-effect-free read. On the service it is a one-line delegation to the port; the port implementation determines whether the answer comes from memory, a method channel, or a native framework query. The in-memory default simply returns the stored status, defaulting to `undetermined` for anything never touched. On a real device the method-channel adapter calls the native `checkPermissions`, which queries the OS without showing any dialog — for example Android inspects `checkSelfPermission` plus the rationale heuristic, and iOS reads the `AVCaptureDevice` / Photos / notification authorization status directly.

```dart
final status = await permissions.check('camera');
if (status == PermissionStatus.undetermined) {
  // Nothing has been decided yet — a request here would prompt.
}
```

Because `check` never prompts, it is the right call in `initState`, on app resume, or before rendering a settings summary. The example app's live panel does exactly this: on mount it loops every registered scope and calls `check` once to paint the initial badges.

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L77-L78), [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L46-L49), [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L27-L31), [live_permission_panel.dart](packages/zuraffa_permissions/example/lib/src/live_permission_panel.dart#L37-L44)

## Step 2 — `request`: the Decision That Governs Prompting
`request` is where the state machine lives. The rule is simple to state and worth internalising: **only an `undetermined` scope prompts; every other status is returned unchanged.** The flow chart below is the exact logic the in-memory adapter runs, and it mirrors the contract every platform adapter honours.

```mermaid
flowchart TD
    A[request scope] --> B{current status?}
    B -->|undetermined| C[Show the OS prompt]
    C --> D[Resolve with the user's answer]
    D --> E[Store the outcome]
    B -->|granted / denied / limited / restricted| F[Return status unchanged]
    B -->|permanentlyDenied| G[Return permanentlyDenied - never re-prompt]
    E --> H[Return PermissionRequestResult]
    F --> H
    G --> H
```

Three consequences follow directly from this chart, and each is verified by a test. First, requests are **idempotent** for a decided scope: asking twice for a `granted` scope returns `granted` both times without a second dialog. Second, `permanentlyDenied` is a **terminal state for prompting** — even a prepared "grant" outcome is ignored, because the OS would not show a dialog either. Third, `limited` and `restricted` (the iOS-flavoured statuses) are treated as already-decided and are never re-prompted. The in-memory adapter defaults an `undetermined` prompt to `granted` when no outcome is prepared, which keeps tests optimistic; a real adapter resolves with the actual OS verdict.

Sources: [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L51-L76), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L128-L192)

## The Result Object and the Six Statuses
`request` resolves with a `PermissionRequestResult` carrying three fields: `scope` (echoing what you asked), `status` (the resolved `PermissionStatus`), and `requestedAt` (epoch milliseconds). You almost always branch on `result.status`. The status enum has six values, and knowing which ones can appear from which platform prevents surprising `switch` statements.

| Status | Meaning | Where it typically arises |
| --- | --- | --- |
| `undetermined` | Never asked / no decision yet | Fresh install; a `check` before any request |
| `granted` | The capability is available | User accepted, or no runtime permission needed |
| `denied` | Refused, but a future request may still prompt | Android rationale still true; iOS first denial |
| `permanentlyDenied` | Refused and the OS will not prompt again | Android rationale false after a prior request; iOS second-denial heuristic |
| `limited` | Partial access (e.g. selected photos) | iOS Photos `.limited`; `locationAlways` when only when-in-use is granted |
| `restricted` | Blocked by policy/parental controls | iOS `.restricted` from AVFoundation |

Sources: [permission_request_result.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission_request_result/permission_request_result.dart#L10-L16), [permission_status.dart](packages/zuraffa_permissions/lib/src/domain/entities/enums/permission_status.dart#L4-L11), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L206-L229)

## Step 3 — `openSettings`: Routing When Asking Is No Longer Possible
`openSettings` is the escape hatch. It returns a `bool` — whether the OS settings page could be launched at all — so you can degrade gracefully on a platform that cannot open it (the default fallback returns `false`). The canonical pattern, and the one the README and the example app both use, is to offer a settings button **only** when the status is `permanentlyDenied`, because that is the one state where `request` will never help the user again.

```dart
final result = await permissions.request('camera');
if (result.status == PermissionStatus.permanentlyDenied) {
  final launched = await permissions.openSettings();
  if (!launched) {
    // Show an in-app explanation instead — settings is unavailable here.
  }
}
```

The example app encodes this exact rule in its UI: the "Open Settings" button is rendered conditionally, gated on the badge reading `permanentlyDenied`, and the snackbar distinguishes "Settings opened" from "Settings unavailable" based on the returned boolean.

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L92-L93), [README.md](packages/zuraffa_permissions/README.md#L7-L14), [live_permission_panel.dart](packages/zuraffa_permissions/example/lib/src/live_permission_panel.dart#L58-L68), [live_permission_panel.dart](packages/zuraffa_permissions/example/lib/src/live_permission_panel.dart#L146-L158)

## The Whole Flow on a Real Device
On Android, iOS, or macOS the same three calls travel down through the port to a native adapter over a method channel. The diagram below shows the layers a single `request` crosses; the key idea for a beginner is that **your code never changes** — only the port implementation swaps from the in-memory default to the method-channel bridge that the federated platform package registers at startup.

```mermaid
flowchart LR
    App[Your app code] --> S[PermissionService]
    S --> P{PermissionPort}
    P -->|tests / no platform| M[InMemoryPermissionAdapter]
    P -->|device| C[MethodChannelPermissionAdapter]
    C --> CH[MethodChannel zuraffa_permissions]
    CH --> A[Android / iOS / macOS native plugin]
    A --> OS[Operating System]
```

The method-channel adapter is a thin translator: it sends the scope list to native, receives a map of wire-status strings, and converts each string into the typed enum — with an **unknown wire value degrading to `undetermined`** so a newer native SDK can never crash an older app. The native side resolves each scope exactly once; Android, for instance, flattens all mapped permissions into a single dialog and then distinguishes `denied` from `permanentlyDenied` using the rationale heuristic.

Sources: [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L19-L61), [permission_platform_interface.dart](packages/zuraffa_permissions_platform_interface/lib/src/permission_platform_interface.dart#L14-L54), [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L128-L187)

## Handling the Error Case: `unknown_scope`
Because `request` guards against unregistered ids, an unrecognised scope throws a `ZuraffaPlatformException` with code `unknown_scope` rather than reaching the OS. This is intentional fail-fast behaviour: a mis-typed scope id is a wiring bug in your own app, and surfacing it immediately is safer than a silent no-op. If you register custom scopes, do so before your first `request`; the registry rejects duplicate ids with a `duplicate_scope` error for the same reason.

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L38-L46), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L82-L90), [permission_test.dart](packages/zuraffa_permissions/test/permission_test.dart#L249-L261)

## Putting It Together: a Beginner's Reference Implementation
The snippet below is the full outcome flow in the order you will actually write it — check to decide, request on user action, and route to settings on permanent denial. It compiles against the public API and mirrors the tested behaviour of the in-memory adapter and the example panel.

```dart
final permissions = PermissionService(); // real adapter on device, in-memory in tests

// 1. Read without prompting.
final before = await permissions.check('camera');

// 2. Ask only when it makes sense (request itself no-ops on decided scopes).
final result = await permissions.request('camera');

// 3. Branch on the resolved status.
switch (result.status) {
  case PermissionStatus.granted:
    openCamera();
  case PermissionStatus.permanentlyDenied:
    await permissions.openSettings();
  case PermissionStatus.denied:
    showExplainWhyWeNeedCamera();
  case PermissionStatus.limited:
  case PermissionStatus.restricted:
    openLimitedCameraUi();
  case PermissionStatus.undetermined:
    retryLater();
}
```

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L66-L97), [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L9-L14), [live_permission_panel.dart](packages/zuraffa_permissions/example/lib/src/live_permission_panel.dart#L46-L68)

## Troubleshooting the Common Surprises
| Symptom | Likely cause | What to do |
| --- | --- | --- |
| A second `request` shows no dialog | The scope is already decided (idempotent) | Read `result.status` instead of expecting a prompt |
| `request` keeps returning `permanentlyDenied` | The OS will not prompt again | Call `openSettings`; do not retry `request` |
| `request` throws `unknown_scope` | The id is not in the registry | Register the custom scope, or fix the typo |
| `openSettings` returns `false` | No platform adapter / unsupported host | Show an in-app explanation instead |
| A brand-new scope reads `undetermined` forever | You only ever `check`, never `request` | Call `request` from the user action that needs it |
| An unexpected status appears on newer OS | Wire value the app does not know | It degrades to `undetermined` — treat as "ask again" |

Sources: [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L51-L79), [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L46-L61), [permission_platform_interface.dart](packages/zuraffa_permissions_platform_interface/lib/src/permission_platform_interface.dart#L56-L73)

## Where to Go Next
Now that the check → request → settings flow is clear, continue with the surrounding catalog pages: [The Eleven Built-in Scopes and Registering Custom Ones](4-the-eleven-built-in-scopes-and-registering-custom-ones) for the scope ids you pass to these calls, [Selecting and Wiring a Platform Adapter in an App](5-selecting-and-wiring-a-platform-adapter-in-an-app) to make `request` hit the real OS, [Status Taxonomy and the Request State Machine](15-status-taxonomy-and-the-request-state-machine) for the deeper model, and [Running the Outcome-Matrix Example App](6-running-the-outcome-matrix-example-app) to see every branch exercised live.