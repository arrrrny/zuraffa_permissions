The iOS adapter is the smallest native surface in this monorepo — **one Swift file, 403 lines, three channel methods** — yet it carries the highest density of platform-specific compromise anywhere in the fleet. Every iOS permission the plugin exposes is a thin, hand-written mapping from a system framework's authorization vocabulary onto the six-value wire taxonomy, and each mapping encodes a decision about what the OS refuses to tell you. This page dissects those mappings framework by framework, then examines the escalation path: how the adapter opens Settings, and why the `permanentlyDenied` heuristic its own documentation describes is, in the shipped code, a deliberate no-op.

Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L1-L58)

## The Package Surface: One Source File, Two Build Systems

The package declares itself as an *endorsed federated implementation* of `zuraffa_permissions`, naming both a native `pluginClass` and a Dart `dartPluginClass` for the iOS platform. That pairing is what makes the adapter self-wiring: an app that depends only on the core package gets real OS permissions on iOS without a single line of registration code. The Dart half performs exactly two assignments — it installs the MethodChannel client as the platform instance, and it installs `MethodChannelPermissionAdapter` as the port factory so the pure-Dart use cases resolve against the real channel. Sources: [pubspec.yaml](packages/zuraffa_permissions_ios/pubspec.yaml#L12-L24), [zuraffa_permissions_ios.dart](packages/zuraffa_permissions_ios/lib/zuraffa_permissions_ios.dart#L8-L13)

The native source is compiled by two independent manifests that must agree on one path. The Swift Package manifest — which the Flutter tool probes — declares a library product named `zuraffa-permissions-ios`, an iOS 13.0 floor, Swift tools 5.9, and a dependency on the Flutter-injected `FlutterFramework` package. The CocoaPods podspec globs the *same* SPM source directory rather than a legacy `Classes/` folder, so a CocoaPods consumer and an SPM consumer build byte-identical Swift. The structural contract test exists precisely to keep those two manifests from drifting apart. Sources: [Package.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Package.swift#L6-L22), [zuraffa_permissions_ios.podspec](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios.podspec#L13-L16), [swift_package_manager_test.dart](packages/zuraffa_permissions_ios/test/swift_package_manager_test.dart#L38-L57)

```mermaid
graph TD
    App["Flutter app<br/>(PermissionService use cases)"] --> Adapter["MethodChannelPermissionAdapter<br/>wire String → PermissionStatus"]
    Adapter --> Client["MethodChannelZuraffaPermissions<br/>MethodChannel('zuraffa_permissions')"]
    Client -->|"checkPermissions / requestPermissions / openSettings"| Swift["ZuraffaPermissionsPlugin (Swift)"]
    Swift --> AV["AVFoundation<br/>camera · microphone"]
    Swift --> Photos["Photos<br/>PHPhotoLibrary"]
    Swift --> UN["UserNotifications<br/>UNUserNotificationCenter"]
    Swift --> Loc["CoreLocation<br/>CLLocationManager"]
    Swift --> Contacts["Contacts · EventKit · LocalAuthentication"]
    Swift --> Settings["UIApplication.openSettingsURLString"]
```

## The Channel Contract: Three Methods, One Dictionary

The native entry point is a single `handle` switch over three method names. Both `checkPermissions` and `requestPermissions` take a bare `List<String>` of scope identifiers as arguments and return a `Map<String, String>` of scope → wire status; `openSettings` takes nothing and returns a `Bool`. Any other method name yields `FlutterMethodNotImplemented`. An argument list that fails the `[String]` cast degrades to an empty array, so a malformed call resolves with an empty map rather than an exception. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L21-L58)

| Method | Arguments | Native return | iOS implementation |
| --- | --- | --- | --- |
| `checkPermissions` | `[String]` scopes | `Map<String,String>` | `checkAll` → per-scope status, never prompts |
| `requestPermissions` | `[String]` scopes | `Map<String,String>` | `requestAll` → per-scope post-prompt status |
| `openSettings` | none | `Bool` | `UIApplication.shared.open(settingsURL)` |
| anything else | — | — | `FlutterMethodNotImplemented` |

Batch fan-out uses the same shape in both directions: a `DispatchGroup` with one `enter()` per scope, an `NSLock` guarding the accumulating dictionary, and `group.notify(queue: .main)` delivering the completed map. Because several underlying APIs are asynchronous and some (location) resolve on a timer, the group is the only thing that guarantees the Dart side receives one complete dictionary rather than a stream of partial ones. Note the main-queue delivery: the completion the Dart layer awaits always lands on the platform thread. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L62-L80), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L108-L126)

On the Dart side of the wire, `_normalize` stringifies every key and value, and the adapter's `_toStatus` maps unknown wire values to `undetermined` — a forward-compatibility guard so a newer native SDK introducing a status can never crash an older app. Sources: [method_channel_zuraffa_permissions.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_zuraffa_permissions.dart#L12-L41), [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L27-L61)

## Scope → Framework Mapping

Each of the eleven built-in scopes resolves to the framework that owns its permission; an unrecognized scope string resolves to `undetermined` on iOS, which is the *opposite* default from the macOS adapter's hard `denied`. The table below is the complete dispatch, read directly from `checkScope` and `requestScope`. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L82-L154)

| Scope id | Framework | Check API | Request API | Distinctive states |
| --- | --- | --- | --- | --- |
| `camera` | AVFoundation | `AVCaptureDevice.authorizationStatus(for: .video)` | `requestAccess(for: .video)` | `restricted` (MDM) |
| `microphone` | AVFoundation | `…authorizationStatus(for: .audio)` | `requestAccess(for: .audio)` | `restricted` |
| `photos` | Photos | `PHPhotoLibrary.authorizationStatus()` | `requestAuthorization` | **`limited`** (iOS 14+ selection) |
| `notifications` | UserNotifications | `getNotificationSettings` | `requestAuthorization([.alert,.badge,.sound])` | provisional/ephemeral folded to `granted` |
| `locationWhenInUse` | CoreLocation | `CLLocationManager.authorizationStatus()` | `requestWhenInUseAuthorization` | polled, no completion API |
| `locationAlways` | CoreLocation | same static status | `requestAlwaysAuthorization` | `authorizedWhenInUse` → **`limited`** |
| `contacts` | Contacts | `CNContactStore.authorizationStatus(for: .contacts)` | `requestAccess(for: .contacts)` | `restricted` |
| `calendar` | EventKit | `EKEventStore.authorizationStatus(for: .event)` | `requestAccess(to: .event)` | iOS 17: `fullAccess` / `writeOnly` |
| `biometrics` | LocalAuthentication | `LAContext.canEvaluatePolicy` | *no prompt* — returns capability | lockout → `restricted` |
| unknown | — | — | — | `undetermined` |

## AVFoundation and Photos: Prompt Once, Then Report

The camera and microphone paths share one guard shape that recurs across almost every scope in the file: **read the current status first, and only call the request API when the answer is `undetermined`**. An already-decided scope short-circuits to `escalate(status:)` without touching the OS, which is what makes `request` idempotent — the system dialog cannot be raised twice for a scope the user has already judged. `AVCaptureDevice.authorizationStatus` maps `.authorized` → `granted`, `.notDetermined` → `undetermined`, `.denied` → `denied`, `.restricted` → `restricted`, with `@unknown default` falling back to `undetermined` so a future OS state never produces a crash. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L156-L180)

```swift
private func requestAV(_ mediaType: AVMediaType,
                       completion: @escaping (String) -> Void) {
  let status = avStatus(for: mediaType)
  if status != undetermined {
    completion(escalate(status: status))
    return
  }
  AVCaptureDevice.requestAccess(for: mediaType) { grantedAccess in
    completion(self.escalate(status: grantedAccess ? self.granted : self.denied))
  }
}
```

Photos is the only scope in the file that can report `limited` from a plain check, and it is the clearest example of the adapter refusing to flatten a genuinely tri-state OS answer into a boolean. `PHPhotoLibrary.authorizationStatus()` distinguishes `.limited` (the user granted access to a subset of the library) from `.authorized`, and `requestAuthorization` carries the same five-way mapping on the way back. Collapsing `limited` into `granted` here would silently destroy information the app may need in order to offer a "select more photos" affordance. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L182-L213)

## Notifications: The Binary Collapse

Notifications are the one place where the iOS adapter **throws away a distinction the OS does provide**. `getNotificationSettings` is asynchronous with no main-thread guarantee, so the check blocks on a `DispatchSemaphore` with a two-second timeout — and then reduces the entire `UNAuthorizationStatus` space to a single boolean. `.authorized`, `.provisional`, and `.ephemeral` all become `granted`; *everything else*, including a decided `.denied`, becomes `undetermined`. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L215-L229)

Two consequences follow, and both are verifiable in the code rather than inferred. First, `check('notifications')` on iOS can never return `denied` — a user who has explicitly refused notifications is reported as never having been asked. Second, if the settings callback does not fire within two seconds, the semaphore times out and `isAuthorized` retains its `false` initialisation, so a slow callback is indistinguishable from a refusal. The macOS adapter, by contrast, maps `.denied` → `denied` and `.notDetermined` → `undetermined` separately, which makes the notification check strictly more informative on the desktop surface than on the phone. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L216-L230)

| `UNAuthorizationStatus` | iOS adapter reports | macOS adapter reports |
| --- | --- | --- |
| `.authorized` / `.provisional` / `.ephemeral` | `granted` | `granted` |
| `.denied` | **`undetermined`** | `denied` |
| `.notDetermined` | `undetermined` | `undetermined` |
| callback exceeds 2 s | `undetermined` | `undetermined` |

The request path is conventional: `requestAuthorization(options: [.alert, .badge, .sound])` resolves to `granted` or `denied`, then passes through `escalate`. Because the OS treats an already-decided notification scope as idempotent, a denied scope is never re-prompted even though the adapter reports it as `undetermined` and therefore *does* call the request API again. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L231-L237)

## Location: Polling Because There Is No Completion

`CLLocationManager` is the only authorization API in the file that offers no completion handler, and the adapter's workaround is the most structurally interesting code in the plugin. After confirming the status is `undetermined`, it schedules the authorization request on the main queue and then **polls the static `CLLocationManager.authorizationStatus()` every 150 ms, up to 200 attempts** — a roughly thirty-second window. The comment records why the window is that wide: an earlier nine-second window wrongly reported `undetermined` for a user who simply took their time reading the dialog. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L239-L298)

```mermaid
sequenceDiagram
    participant Dart
    participant Plugin
    participant OS as CLLocationManager
    Dart->>Plugin: requestPermissions(["locationWhenInUse"])
    Plugin->>OS: authorizationStatus() (static)
    OS-->>Plugin: notDetermined
    Plugin->>OS: requestWhenInUseAuthorization() on main queue
    loop every 0.15s, max 200 attempts (~30s)
        Plugin->>OS: authorizationStatus() (static)
        OS-->>Plugin: authorizedWhenInUse
    end
    Plugin-->>Dart: {"locationWhenInUse": "granted"}
```

A retention detail repays attention here. The `CLLocationManager` instance is a local `let` captured only by the short-lived scheduling closure; nothing in the plugin holds it as a property, and the polling loop queries the **static** class method rather than the instance. The plugin therefore never relies on the manager surviving the request call — the system owns the dialog, and the poll observes the process-wide authorization state. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L270-L297)

The two location scopes deliberately disagree about what "granted" means, and the asymmetry is correct rather than accidental:

| OS status | `locationWhenInUse` reports | `locationAlways` reports |
| --- | --- | --- |
| `.authorizedAlways` | `granted` | `granted` |
| `.authorizedWhenInUse` | `granted` | **`limited`** |
| `.notDetermined` | `undetermined` | `undetermined` |
| `.denied` / `.restricted` | `denied` / `restricted` | `denied` / `restricted` |

Asking for *always* while the user has only granted *when-in-use* is a partial grant, and reporting it as `limited` is the only honest answer; asking for *when-in-use* is fully satisfied by either grant. This is the second scope, after photos, where the adapter preserves a partial-success state instead of rounding it up. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L241-L259)

The location request path is also the only one in the fleet with a documented physical-device verification record: a cabled iPhone 12 Pro Max on iOS 18.7.1, where `request('locationWhenInUse')` resolved to `granted`, and where the poll window had to be widened to ~30 s on both Apple plugins. The example app's `Info.plist` carries exactly one usage description — `NSLocationWhenInUseUsageDescription` — because `requestWhenInUseAuthorization` **crashes on a real device** without it. Any app adopting the other scopes must add their own keys. Sources: [verification.md](specs/001-permission-port/tdd/verification.md#L140-L148), [Info.plist](packages/zuraffa_permissions/example/ios/Runner/Info.plist#L69-L70), [location_request_test.dart](packages/zuraffa_permissions/example/integration_test/location_request_test.dart#L7-L21)

## Contacts, Calendar, and Biometrics

Contacts follows the standard guard-then-request shape with `CNContactStore`, and can report `restricted` when a configuration profile denies the store. Calendar is the only scope with a version fork: on iOS 17 and above, EventKit splits access into `.fullAccess` (→ `granted`) and `.writeOnly` (→ `limited`), while the pre-17 branch knows only `.authorized`. The `#available(iOS 17.0, *)` check is what lets one binary report `limited` on modern systems and `granted` on older ones without a runtime crash. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L300-L356)

Biometrics is the structural outlier: **it has no request path at all**. `requestScope` short-circuits to `biometricsStatus()` with a comment explaining that LocalAuthentication needs no permission prompt — it is usable the moment the device has enrolled biometrics. The check is a capability probe, `canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics)`, and its `LAError` codes are mapped onto the wire taxonomy in a way that distinguishes a *policy* problem from a *hardware* problem. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L147-L150), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L358-L379)

| `LAError` code | Wire status | Meaning for the app |
| --- | --- | --- |
| `canEvaluatePolicy` succeeds | `granted` | biometrics usable now |
| `.biometryNotEnrolled` | `denied` | no face/fingerprint enrolled |
| `.biometryLockout` | `restricted` | too many attempts — policy-blocked |
| `.biometryNotAvailable` | `denied` | no biometric hardware |
| any other error | `denied` | conservative default |

## Escalation: `openSettings` Works, `permanentlyDenied` Does Not

Escalation on iOS has two halves, and only one of them is implemented. The half that works is `openSettings()`: it builds `UIApplication.openSettingsURLString`, guards on `canOpenURL`, opens, and returns whether the launch was possible. The Dart client coerces a `null` result to `false`, and the port surfaces that boolean verbatim, so the app can distinguish "Settings opened" from "Settings unavailable" in its UI. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L381-L389), [method_channel_zuraffa_permissions.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_zuraffa_permissions.dart#L32-L36), [matrix_controller.dart](packages/zuraffa_permissions/example/lib/src/matrix_controller.dart#L143-L153)

The half that does not work is the permanent-denial heuristic. The plugin's own header comment describes a request-count heuristic: a second denial of the same scope after an explicit request should be reported as `permanentlyDenied`. The supporting state exists — `requestedScopes` is a `Set<String>` populated at the entry of every `requestScope` — but a repository-wide search finds exactly two references to it: the declaration and the `insert`. **It is never read.** The `escalate(status:)` function that is supposed to consult it accepts a status and returns it unchanged. Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L9-L34), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L128-L131), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L391-L401)

| Documented intent | Shipped behaviour |
| --- | --- |
| "a second denial of the same scope after a request is reported as `permanentlyDenied`" | `escalate` returns its argument; `permanentlyDenied` is never emitted |
| "`requestedScopes` — scopes this process has requested at least once" | written on every request, never read |
| "the Dart layer decides when to offer `openSettings`" | consistent with the code — the Dart layer does own that decision |

The downstream consequence is precise and worth stating plainly rather than glossing: **the wire string `permanentlyDenied` never crosses the channel from iOS**, so the port's FR-005 no-re-prompt branch is unreachable on that platform, and the outcome-matrix example's Open Settings button — which is rendered only `if (permanentlyDenied)` — never appears on iOS even for a scope the user has firmly refused. The user-visible behaviour is nevertheless close to correct, because the OS itself will not re-prompt a decided scope: the adapter keeps calling the request API, the system silently returns the standing answer, and `denied` comes back. What is lost is not correctness but *routing* — the app is never told to send the user to Settings, which is the one action that can actually change a denied iOS permission. Sources: [permission_port.dart](packages/zuraffa_permissions/lib/src/domain/permission/permission_port.dart#L11-L23), [scope_flow_tile.dart](packages/zuraffa_permissions/example/lib/src/scope_flow_tile.dart#L72-L95)

## What CI Verifies, and What It Cannot

The iOS member is gated in CI exactly like every other federated member — `flutter pub get`, `flutter analyze`, `flutter test --concurrency=2`, `pub publish --dry-run` — but the job runs on `ubuntu-latest`, and the only test in the package is a **structural** one that reads `Package.swift` and the podspec as text. The Swift source is never compiled, and no simulator is ever booted. The suite asserts that the SPM manifest exists where the Flutter tool probes for it, that it declares the `zuraffa-permissions-ios` library product with `.iOS("13.0")` and `swift-tools-version: 5.9`, that it depends on `../FlutterFramework`, that native sources live under the SPM layout, that `ios/Classes` is gone, and that the podspec globs the same directory. Sources: [test.yml](.github/workflows/test.yml#L43-L59), [test.yml](.github/workflows/test.yml#L81-L92), [swift_package_manager_test.dart](packages/zuraffa_permissions_ios/test/swift_package_manager_test.dart#L15-L57)

| Verification layer | What it proves about the iOS adapter | Where it runs |
| --- | --- | --- |
| Structural SPM contract test | both build manifests point at one source layout | CI, ubuntu |
| Dart-side channel tests | wire strings map onto `PermissionStatus` | CI, ubuntu |
| `integration_test/permission_test.dart` | non-blocking `check` round-trips the real channel | macOS 15.7.9 / Pixel API 37 / iOS Simulator iPhone 16e |
| `integration_test/location_request_test.dart` | `request` engages the real system dialog | physical iPhone 12 Pro Max, iOS 18.7.1 |

Behavioural claims about the mappings on this page — the notification collapse, the `limited` states, the thirty-second poll, the absent `permanentlyDenied` — are therefore verified by source reading and by the recorded device cycles, not by an automated native build. That is the honest boundary of the adapter's test coverage, and it is the reason a change to this file warrants a real-device run before release. Sources: [verification.md](specs/001-permission-port/tdd/verification.md#L140-L148), [location_request_test.dart](packages/zuraffa_permissions/example/integration_test/location_request_test.dart#L34-L55)

## Where to Go Next

The macOS adapter is the natural counter-reading: it shares the Swift structure but hard-denies camera and location without prompting, distinguishes notification `denied`, and has no `escalate` function at all — see [macOS Adapter: Desktop Parity and the Silent-Deny Contract](21-macos-adapter-desktop-parity-and-the-silent-deny-contract). For how the wire strings on this page are produced and consumed on both ends, read [The Wire Protocol: Platform Interface, MethodChannel, and Status Bridging](13-the-wire-protocol-platform-interface-methodchannel-and-status-bridging), and for why a native string vocabulary is allowed to exist at all, [Ports and Adapters: Why the Contract Is Technology-Agnostic](11-ports-and-adapters-why-the-contract-is-technology-agnostic). The six-value taxonomy these mappings target — including the `permanentlyDenied` state iOS never emits — is specified in [Status Taxonomy and the Request State Machine](15-status-taxonomy-and-the-request-state-machine), and the source-level comparison technique used throughout this page is generalised in [Parity Testing Native Behavior at the Source Level](22-parity-testing-native-behavior-at-the-source-level).