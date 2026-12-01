The macOS adapter is the smallest native package in the fleet — one Swift file, one Dart entrypoint — yet it carries the densest contract in the repository. It exists to let an adopting desktop app retire a bespoke permission channel with **zero behavior change**, and it enforces that promise through an unusual mechanism: a **silent-deny contract** in which unsupported scopes (camera, location, anything unknown) resolve to `denied` without ever raising an OS dialog, pinned by tests that read the Swift source as text. This page dissects that adapter end to end: its registration path, its per-scope framework mapping, the notification parity rules, and the source-level test harness that guards them.

Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L10-L20), [spec.md](specs/014-macos-notification-parity/spec.md#L7-L16)

## The Shape of the Adapter

macOS shares its framework-level permission surfaces with iOS — AVFoundation, Photos, Contacts, EventKit, LocalAuthentication — and routes notifications through the same `UNUserNotificationCenter` framework (macOS 10.14+). What makes the desktop surface distinct is not the frameworks but the **product decision** layered on top: camera and location are declared unsupported, and the plugin's header comment states the contract explicitly before a single line of code executes.

```mermaid
flowchart TB
    subgraph Dart["Dart (app process)"]
        APP["App code<br/>PermissionService / PermissionPort"] --> MCA["MethodChannelPermissionAdapter<br/>(platform interface package)"]
        MCA --> ZPP["ZuraffaPermissionsPlatform.instance<br/>MethodChannelZuraffaPermissions"]
    end
    subgraph Wire["MethodChannel: zuraffa_permissions"]
        CH["checkPermissions / requestPermissions / openSettings"]
    end
    subgraph Native["Swift plugin (macOS)"]
        P["ZuraffaPermissionsPlugin<br/>checkAll / requestAll / openSettings"]
        AV["AVFoundation (microphone)"] & PH["Photos"] & UN["UserNotifications"] & CN["Contacts"] & EK["EventKit"] & LA["LocalAuthentication"]
        P --> AV & PH & UN & CN & EK & LA
    end
    ZPP --> CH --> P
```

The Dart side of the package is a single `registerWith()` call that performs two wirings at once: it installs the `MethodChannelZuraffaPermissions` as the platform interface instance, and it sets the port factory so any app depending on this package gets the real OS-backed `PermissionPort` by default. This is the federated registration pattern described in [Federated Registration: From registerWith() to the Default Port](12-federated-registration-from-registerwith-to-the-default-port), specialized to macOS.

Sources: [zuraffa_permissions_macos.dart](packages/zuraffa_permissions_macos/lib/zuraffa_permissions_macos.dart#L4-L13), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L10-L19)

## The Silent-Deny Contract

The contract's core rule is stated twice in the Swift source — once in `checkScope` and once in `requestScope` — and it is deliberately redundant. For `camera`, `locationWhenInUse`, and `locationAlways`, both methods complete immediately with `denied`; the comments are emphatic that **no OS dialog may ever appear** for these scopes. The `default` arm extends the same rule to unknown scope identifiers: denied, never `undetermined`, never a prompt. The rationale is recorded in the parity spec: the adopting app's macOS product decision (its spec 011) declares camera and location "not applicable to the macOS desktop experience," and the app's settings-routing flow is built on the assumption that macOS never raises those dialogs.

| Scope class | `check` result | `request` result | Prompt machinery retained? |
| --- | --- | --- | --- |
| `camera`, `locationWhenInUse`, `locationAlways` | `denied` | `denied` | No — no `AVMediaType.video`, no `CLLocationManager` |
| Unknown scope id | `denied` | `denied` | No — default arm denies |
| Supported scopes | live OS status | prompt iff `undetermined` | Yes, per-framework |

The "no dead prompt code" clause is as important as the deny itself: the parity suite asserts that `CLLocationManager` and `AVMediaType.video` appear **nowhere** in the plugin source, because dead prompt machinery would contradict the pinned rule — a future contributor could re-wire it by accident. Note the asymmetry with `check` on supported scopes: `check` never prompts anywhere (it only reads status), so the silent-deny rule for camera/location on the check path is about *reporting*, while on the request path it is about *never raising UI*.

Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L77-L100), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L124-L148), [spec.md](specs/014-macos-notification-parity/spec.md#L39-L43), [spec.md](specs/014-macos-notification-parity/spec.md#L104-L108)

## Notification Parity: UNUserNotificationCenter

Notifications are the scope the whole parity effort (issue #14, zik_zak spec 1206) was built around, and its mapping rules are the most subtle in the plugin. `notificationStatus()` runs `getNotificationSettings` and folds the authorization status as follows: `.authorized`, `.provisional`, and `.ephemeral` all map to `granted` — the plugin treats every grant shape as a grant and leaves provisional folding to the app's own boundary; `.denied` maps to `denied`; `.notDetermined` maps to `undetermined`. The critical invariant, tested explicitly, is that **a denied scope must never collapse into `undetermined`**: the app routes a denied scope to Settings and an undetermined one back into `request`, so conflating them would break the settings-routing flow.

`requestNotifications` calls `requestAuthorization(options: [.alert, .badge, .sound])` and maps the boolean outcome onto `granted`/`denied`. Idempotency is delegated to the OS: an already-decided scope resolves immediately without a dialog (the spec's FR-005 no-reprompt contract), so a denied scope is never re-prompted — only Settings can change the answer. One implementation detail worth noting for advanced readers: `notificationStatus` is synchronous from Dart's perspective, so it bridges the async `getNotificationSettings` callback with a `DispatchSemaphore` and a 2-second timeout, defaulting to `undetermined` if the callback never fires.

Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L207-L241), [spec.md](specs/014-macos-notification-parity/spec.md#L29-L34), [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L72-L96)

## The Remaining Scopes at a Glance

Beyond notifications, the plugin maps six supported scopes onto their native frameworks, each following the same shape: read status, and on `request` short-circuit unless the status is `undetermined`. The table below is the complete desktop surface.

| Scope | Framework / API | Status mapping notes |
| --- | --- | --- |
| `microphone` | AVFoundation (`AVCaptureDevice`) | `.authorized`→granted, `.notDetermined`→undetermined, `.denied`→denied, `.restricted`→restricted |
| `photos` | Photos (`PHPhotoLibrary`) | Adds `.limited`→limited; request uses the block-based `requestAuthorization` |
| `contacts` | Contacts (`CNContactStore`) | `.restricted`→restricted; request short-circuits on decided statuses |
| `calendar` | EventKit (`EKEventStore`) | macOS 14+: `.fullAccess`→granted, `.writeOnly`→limited; pre-14 uses `.authorized` only |
| `biometrics` | LocalAuthentication (`LAContext`) | No prompt — `canEvaluatePolicy` maps `biometryNotEnrolled`/`biometryNotAvailable`→denied, `biometryLockout`→restricted |
| `notifications` | UserNotifications | See previous section |

Two details reward attention. First, the calendar scope is the only one with a **version fork**: on macOS 14+ the switch handles `.fullAccess` and `.writeOnly` (mapping write-only access to `limited`), while the pre-14 branch handles only `.authorized` — a clean example of availability-conditional taxonomy inside a single function. Second, biometrics is check-only by design: `requestScope` routes `biometrics` to `biometricsStatus()` rather than any prompt, because `LAContext.canEvaluatePolicy` is itself the probe. Every `@unknown default` arm degrades to `undetermined`, keeping the plugin forward-compatible with new OS status cases.

Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L150-L205), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L243-L318)

## openSettings: Deep-Link Parity, Not Just "Settings Opens"

The `openSettings` implementation is three lines long but carries a full requirement (FR-2). It deep-links `x-apple.systempreferences:com.apple.Notifications-Settings` — the exact pane the adopting app routes to today — and returns `NSWorkspace.shared.open(url)` as the port's boolean. The parity suite pins both halves of this: the URL string must be present, the legacy `com.apple.preference.security` (Security & Privacy) destination must be **absent**, and the return statement must be the `NSWorkspace` launch result. The spec is explicit that "parity is the contract, not just 'Settings opens'": landing on the wrong pane would be a behavior change for the adopting app.

Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L320-L334), [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L116-L150), [spec.md](specs/014-macos-notification-parity/spec.md#L35-L38)

## Batching and Concurrency

Both `checkAll` and `requestAll` accept a `[String]` of scopes and must return a `[String: String]` map. The plugin solves fan-out with a textbook `DispatchGroup` + `NSLock` pattern: each scope enters the group, its completion writes into the dictionary under the lock and leaves the group, and `group.notify(queue: .main)` fires the single `FlutterResult` once every scope has resolved. Two properties follow. First, completion is guaranteed on the **main queue**, which is what the MethodChannel expects. Second, per-scope callbacks may arrive on arbitrary framework queues (AVFoundation, EventKit, and the notification semaphore all complete off-main), so the lock is not optional — it is the correctness boundary of the batch. The wire vocabulary itself (`granted`, `denied`, `permanentlyDenied`, `undetermined`, `restricted`, `limited`) is defined once in the platform interface and mirrored verbatim as private constants in the Swift plugin, then mapped back to the typed enum by `MethodChannelPermissionAdapter`, with unknown wire values degrading to `undetermined` for forward compatibility.

Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L23-L29), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L57-L75), [permission_platform_interface.dart](packages/zuraffa_permissions_platform_interface/lib/src/permission_platform_interface.dart#L3-L12), [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L46-L61)

## Source-Level Parity Testing

The shared CI pool has no macOS test harness, so the native rules are pinned at **source level**: the Dart test suite reads `SwiftZuraffaPermissionsPlugin.swift` as text and asserts on its contents. The mechanism is a small helper, `bodyOf(source, name)`, that slices one `private func` body from its declaration to the next declaration and strips line comments, so assertions match code rather than prose. Around that helper, the suite is organized into four groups that mirror the contract: notification check/request semantics (including the "denied is never undetermined" arm-level assertion), `openSettings` pane parity, and unsupported scopes denying silently — the last group asserting both the presence of the deny arms and the **absence** of `CLLocationManager`, `AVMediaType.video`, `requestAV(.video`, and `requestLocation(`, plus a default-arm check that unknown scopes resolve to `completion(denied)` and never to `undetermined`. This approach is the same read-the-source reach used by the SPM contract suite, and it is the pragmatic price of a pool without Mac runners — the trade-off being that the tests verify the contract's *text*, not its runtime behavior, which is why real-device verification (macOS 15.7.9) is recorded in the changelog.

Sources: [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L5-L36), [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L152-L231), [swift_package_manager_test.dart](packages/zuraffa_permissions_macos/test/swift_package_manager_test.dart#L5-L9), [CHANGELOG.md](packages/zuraffa_permissions_macos/CHANGELOG.md#L49-L56)

## Build and Distribution: Dual CocoaPods/SPM Support

The plugin ships in the Swift Package Manager layout the Flutter tool probes (`macos/zuraffa_permissions_macos/Package.swift`, declaring the `zuraffa-permissions-macos` library product, `.macOS("10.15")`, and the Flutter-injected `FlutterFramework` dependency), while the podspec keeps CocoaPods consumers building the **same** sources from the SPM source directory — `s.source_files` points at `zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/**/*`, and the legacy `macos/Classes` layout is asserted gone. The structural contract suite pins all of this: manifest name, product name, deployment target, tools version, the `FlutterFramework` path dependency, and the podspec's source glob and `FlutterMacOS` dependency. One deployment note for app authors: the example's macOS `Info.plist` carries no usage-description keys, consistent with the desktop surface — the supported scopes' prompts require the matching `NS...UsageDescription` entries and entitlements in the *consuming* app, as the package README states.

Sources: [Package.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Package.swift#L1-L36), [zuraffa_permissions_macos.podspec](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos.podspec#L4-L17), [swift_package_manager_test.dart](packages/zuraffa_permissions_macos/test/swift_package_manager_test.dart#L24-L59), [README.md](packages/zuraffa_permissions_macos/README.md#L21-L29)

## Where the Contract Fits in the Bigger Picture

The macOS adapter is best understood as the desktop specialization of patterns established elsewhere in the fleet: the wire protocol and status bridging in [The Wire Protocol: Platform Interface, MethodChannel, and Status Bridging](13-the-wire-protocol-platform-interface-methodchannel-and-status-bridging), the registration seam in [Federated Registration: From registerWith() to the Default Port](12-federated-registration-from-registerwith-to-the-default-port), and the full status taxonomy in [Status Taxonomy and the Request State Machine](15-status-taxonomy-and-the-request-state-machine). Its parity rules were introduced by the spec-driven flow recorded in [Spec-Driven Development: Specs, Tasks, and TDD Records](9-spec-driven-development-specs-tasks-and-tdd-records). To see the same contract enforced on the other Apple platform, continue to [iOS Adapter: AVFoundation, Photos, Notifications, Location, and Escalation](20-ios-adapter-avfoundation-photos-notifications-location-and-escalation); for the source-level testing methodology shared with the SPM suite, read [Parity Testing Native Behavior at the Source Level](22-parity-testing-native-behavior-at-the-source-level).