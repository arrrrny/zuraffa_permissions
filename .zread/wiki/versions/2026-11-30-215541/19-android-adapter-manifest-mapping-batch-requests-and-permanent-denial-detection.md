The Android adapter is the smallest package in the fleet by file count and the densest by decision count: one Dart entrypoint of fourteen lines, one Kotlin plugin of 398 lines, and one library manifest of twenty-three lines together encode every rule that governs how a Dart `PermissionStatus` is derived from the Android runtime-permission model. This page dissects those three artifacts — the **scope→permission mapping** that makes eleven platform-neutral scope ids resolve against `android.Manifest.permission.*`, the **single-dialog batch algorithm** that collapses N scopes into one `requestPermissions` call and fans the single OS verdict back out to N scopes, and the **three-signal permanent-denial heuristic** (`checkSelfPermission` + `shouldShowRequestPermissionRationale` + an in-process `hasEverRequested` set) that separates "denied, ask again" from "denied, only Settings can fix it". The wire vocabulary itself is covered in [The Wire Protocol: Platform Interface, MethodChannel, and Status Bridging](13-the-wire-protocol-platform-interface-methodchannel-and-status-bridging); here the focus is what the Kotlin side does with it.

## The Adapter's Two Halves and What Each Owns

Android contributes exactly two code artifacts, and the split is deliberate: the Dart half owns **registration**, the Kotlin half owns **policy**. `ZuraffaPermissionsAndroid.registerWith()` installs `MethodChannelZuraffaPermissions` as the platform-interface instance and registers a `MethodChannelPermissionAdapter` factory as the app-facing port, so an app that merely depends on the package is routed to real OS permissions with no hand wiring; the plugin declaration in `pubspec.yaml` names `pluginClass: ZuraffaPermissionsPlugin` for the native side and `dartPluginClass: ZuraffaPermissionsAndroid` for that Dart side, which is what makes the package an *endorsed* federated implementation rather than a manual dependency.
Sources: [zuraffa_permissions_android.dart](packages/zuraffa_permissions_android/lib/zuraffa_permissions_android.dart#L4-L13), [pubspec.yaml](packages/zuraffa_permissions_android/pubspec.yaml#L12-L25)

Every policy decision — which Android permission a scope means, when to skip the dialog, how to read a denial — lives in `ZuraffaPermissionsPlugin`, which implements four Flutter interfaces at once: `FlutterPlugin` (channel lifecycle), `MethodCallHandler` (the three wire methods), `ActivityAware` (acquiring and re-acquiring the `Activity` across configuration changes), and `PluginRegistry.RequestPermissionsResultListener` (receiving the OS verdict). The channel name is the fleet-wide constant `zuraffa_permissions`, and the request code is the fixed sentinel `40771` used to recognize the plugin's own callbacks and reject everyone else's.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L35-L52), [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L85-L122)

```mermaid
flowchart TD
    A["Flutter app: PermissionService.request('camera')"] --> B["MethodChannelPermissionAdapter<br/>(Dart, platform interface package)"]
    B --> C["MethodChannel 'zuraffa_permissions'<br/>requestPermissions([scope])"]
    C --> D["ZuraffaPermissionsPlugin.onMethodCall"]
    D --> E{"runtime permission<br/>already granted?"}
    E -- yes --> F["immediate map: granted"]
    E -- no --> G["flatten + distinct<br/>one ActivityCompat.requestPermissions"]
    G --> H["OS dialog / silent denial"]
    H --> I["onRequestPermissionsResult(40771)"]
    I --> J{"all mapped permissions<br/>granted?"}
    J -- yes --> K["granted"]
    J -- no --> L{"shouldShowRequestPermissionRationale?"}
    L -- true --> M["denied"]
    L -- false --> N["permanentlyDenied"]
    F --> O["Map&lt;scope, wire status&gt;"]
    K --> O
    M --> O
    N --> O
    O --> P["_toStatus → typed PermissionStatus"]
```

The `ActivityAware` half exists because none of the interesting APIs are context-only: `shouldShowRequestPermissionRationale` and `requestPermissions` both require an `Activity`, so the plugin nulls `activity` on detach (including the config-change detach) and re-registers itself as a result listener on reattach. Every path that needs the activity degrades explicitly rather than crashing — a fact that becomes important in the batch and settings sections below.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L106-L122)

## Manifest Mapping: Eleven Scope Ids Against the Android Permission Model

The mapping table is a single `when` expression, `androidPermissionsFor(scope)`, and it is the only place where the platform-neutral vocabulary touches Android's. Each of the eleven built-in scope ids resolves to a list of Android permissions, and the list — not a single value — is the unit of resolution: a scope counts as granted only when **every** permission in its list is granted, which is how composite scopes such as calendar (read *and* write) and location (coarse *and* fine) stay atomic from Dart's point of view.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L193-L228), [built_in_permission_scopes.dart](packages/zuraffa_permissions/lib/src/domain/entities/scopes/built_in_permission_scopes.dart#L7-L102)

| Scope id | Android permission(s) | Version condition |
| --- | --- | --- |
| `camera` | `CAMERA` | all supported SDKs |
| `microphone` | `RECORD_AUDIO` | all supported SDKs |
| `locationWhenInUse` | `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION` | both required |
| `locationAlways` | `ACCESS_FINE_LOCATION`, `ACCESS_BACKGROUND_LOCATION` | background requested separately on 10+ |
| `storage` | `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE` | only below Android 11; empty (scoped storage) from R up |
| `contacts` | `READ_CONTACTS` | all supported SDKs |
| `calendar` | `READ_CALENDAR`, `WRITE_CALENDAR` | both required |
| `notifications` | `POST_NOTIFICATIONS` | from API 33 (TIRAMISU); empty below |
| `biometrics` | `USE_BIOMETRIC` | all supported SDKs |
| `photos` | *unmapped* → empty list | no Android equivalent; resolves `undetermined` |
| `tracking` | *unmapped* → empty list | ATT is iOS-only; resolves `undetermined` |

Two entries deserve emphasis because they are the ones that surprise Dart developers. `locationAlways` is not a superset request in disguise — background location rides on top of fine location but must be requested as its own permission on Android 10+, so the scope deliberately resolves through the **combined** grant rather than through fine location alone. And `storage` is version-conditional in the mapping itself: below Android 11 it maps to the two external-storage permissions, while from Android 11 (R) upward it maps to an empty list because scoped storage leaves an app nothing to request at runtime; the empty list then resolves as *granted by construction* in the check and request paths, not as undetermined.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L202-L245), [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L253-L269)

The empty list is overloaded, and reading it correctly requires the surrounding branch. In `checkAll` and `requestAll` an empty mapping means one of three things, disambiguated by scope id and SDK level: `notifications` below API 33 is **granted** (no runtime permission exists), `storage` from API 30 up is **granted** (scoped storage), and everything else with an empty mapping is **undetermined** — which is precisely the `photos` / `tracking` case, and also the fallback for any unrecognized or custom scope id. A custom scope registered on the Dart side therefore reaches Android as an unknown string and returns `undetermined` rather than an error.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L247-L280), [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L319-L335)

### The Library Manifest as a Merge Contract

The plugin's `AndroidManifest.xml` declares every permission the mapping can produce, and the comment at its head states the reason: apps still declare what they use, but the plugin declares them too *so the mapping resolves even when only the plugin is present*. In a Flutter build the library manifest is merged into the app manifest, which is why the outcome-matrix example app's own manifest declares no permissions at all and still exercises the full matrix — the merge supplies them. Two declarations carry `maxSdkVersion` caps that mirror the version-conditional mapping: `READ_EXTERNAL_STORAGE` stops at API 32 and `WRITE_EXTERNAL_STORAGE` at API 29, matching the fact that the code only requests external storage below Android 11.
Sources: [AndroidManifest.xml](packages/zuraffa_permissions_android/android/src/main/AndroidManifest.xml#L3-L20), [AndroidManifest.xml](packages/zuraffa_permissions/example/android/app/src/main/AndroidManifest.xml#L1-L45)

| Manifest declaration | Cap | Corresponding code path |
| --- | --- | --- |
| `READ_EXTERNAL_STORAGE` | `maxSdkVersion="32"` | requested only when `SDK_INT < R` |
| `WRITE_EXTERNAL_STORAGE` | `maxSdkVersion="29"` | requested only when `SDK_INT < R` |
| `POST_NOTIFICATIONS` | none | requested only when `SDK_INT >= TIRAMISU` |
| `ACCESS_BACKGROUND_LOCATION` | none | requested via `locationAlways` |

## Batch Requests: One Dialog, One Verdict, N Scopes

The wire method takes a list and returns a map, and the Kotlin side honors that shape end to end even though the OS only offers a per-call dialog. `requestAll` partitions the incoming scopes into two buckets: an `immediate` map of scopes that need no dialog (empty permission list with the granted-by-construction rules above, or permissions already `PERMISSION_GRANTED` in the current context) and a `toRequest` map of scope → permission list for everything else. If `toRequest` is empty the result resolves synchronously with the immediate statuses; the batch path only engages when there is real work.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L311-L349)

The batch itself is a flatten-and-distinct: all permission lists of all pending scopes are concatenated, deduplicated, and submitted in a **single** `ActivityCompat.requestPermissions` call under the fixed `REQUEST_CODE`. The pending state is stashed in exactly two fields — `pendingRequestScopes` (the scope→permissions partition, needed to fan the verdict back out) and `pendingRequestResult` (the single Flutter `Result` to resolve) — which means the plugin supports one in-flight batch at a time and a second concurrent request would overwrite the first. Because the OS answers a batch atomically, one dialog yields one verdict that must be projected onto every scope that participated.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L58-L62), [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L351-L361)

```mermaid
sequenceDiagram
    participant D as Dart adapter
    participant P as Kotlin plugin
    participant OS as Android runtime
    D->>P: requestPermissions([camera, calendar, photos])
    P->>P: partition → immediate{photos: undetermined}
    P->>P: toRequest{camera:[CAMERA], calendar:[READ,WRITE]}
    P->>P: flat = [CAMERA, READ_CALENDAR, WRITE_CALENDAR]
    P->>OS: requestPermissions(flat, 40771)
    OS-->>P: onRequestPermissionsResult(grantResults)
    P->>P: granted set = {CAMERA, READ_CALENDAR}
    P->>P: camera → granted, calendar → denied/permanentlyDenied
    P-->>D: {camera: granted, calendar: ..., photos: undetermined}
```

The projection rule in `onRequestPermissionsResult` is the heart of the batch: the callback's parallel `permissions` / `grantResults` arrays are folded into a set of granted Android permissions, then each pending scope is resolved by `androidPermissions.all { it in grantedPermissions }`. A scope whose list is empty resolves `undetermined` ("unknown scope on Android: nothing to request"); a scope fully covered resolves `granted`; anything else is a denial, which is then refined by the rationale signal. Every scope in the pending map is also added to `hasEverRequested` at this point, and the pending fields are cleared before the result is emitted so a stray duplicate callback cannot resolve twice.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L128-L187)

Two degradation paths follow from the same structure and are worth knowing before you debug a "stuck" request. First, if `activity` is `null` when `requestAll` runs with a non-empty `toRequest`, the method resolves **only** the immediate map and drops the pending scopes entirely — the Dart adapter then reads the missing keys as `undetermined`, since its status mapper falls through to `undetermined` for any absent or unknown wire value. Second, the pre-M branch that resolves install-time permissions from the context is unreachable in practice: the module sets `minSdk = 23`, and `Build.VERSION_CODES.M` is 23, so the `SDK_INT >= M` guard is always satisfied.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L346-L380), [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L46-L61), [build.gradle](packages/zuraffa_permissions_android/android/build.gradle#L26-L32)

Batch requests also mean the rationale probe is per-scope but sampled from a single permission: the denial branch consults `shouldShowRequestPermissionRationale` on `androidPermissions.first()` only. For single-permission scopes that is exact; for composite scopes such as `calendar` or `locationWhenInUse` the verdict reflects the first permission in the list, not the one that actually failed. This is a deliberate simplification of an API that has no batch form, and it is the one place where the batch projection is not strictly per-permission accurate.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L170-L183)

## Permanent-Denial Detection: Three Signals, Two Code Paths

Android exposes no `isPermanentlyDenied` API, so the adapter reconstructs the concept from three signals and applies them differently depending on whether a check or a request just happened. The signals are: `ContextCompat.checkSelfPermission` (is it granted at all), `ActivityCompat.shouldShowRequestPermissionRationale` (would the OS still show a dialog — the platform's own "not yet permanently denied" hint), and the plugin's private `hasEverRequested` set (has this scope completed a request cycle in this process). The taxonomy they produce is the same six-value wire vocabulary the Dart enum declares, and the Kotlin constants are an explicit mirror of `PermissionWireStatus`.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L22-L52), [permission_platform_interface.dart](packages/zuraffa_permissions_platform_interface/lib/src/permission_platform_interface.dart#L5-L12), [permission_status.dart](packages/zuraffa_permissions/lib/src/domain/entities/enums/permission_status.dart#L4-L11)

| Signal state | `checkScope` verdict | Post-request verdict |
| --- | --- | --- |
| all mapped permissions granted | `granted` | `granted` |
| not granted, rationale `true` | `denied` | `denied` |
| not granted, rationale `false`, scope in `hasEverRequested` | `permanentlyDenied` | `permanentlyDenied` |
| not granted, rationale `false`, never requested | `undetermined` | *unreachable* (request adds the scope first) |
| empty permission list, `notifications` < 33 or `storage` ≥ 30 | `granted` | `granted` |
| empty permission list, otherwise (`photos`, `tracking`, unknown) | `undetermined` | `undetermined` |

The check path is a pure read: `checkAll` walks the scopes, short-circuits the granted-by-construction cases, and delegates the rest to `checkScope`, which needs both a non-null context and a non-null activity to produce anything better than `undetermined`. The request path can never return `undetermined` for a permission that was actually asked, because the result listener inserts the scope into `hasEverRequested` **before** evaluating the rationale — a denial with rationale `false` immediately after a request is therefore always `permanentlyDenied`, never `undetermined`.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L247-L309)

```mermaid
stateDiagram-v2
    [*] --> Undetermined: never requested
    Undetermined --> Granted: request → all granted
    Undetermined --> Denied: request → rationale true
    Undetermined --> PermanentlyDenied: request → rationale false
    Denied --> Granted: request → all granted
    Denied --> PermanentlyDenied: request → rationale false
    PermanentlyDenied --> Granted: user changes OS settings
    Granted --> Denied: user revokes in OS settings
    note right of PermanentlyDenied
      check() reports permanentlyDenied only
      while hasEverRequested still holds the scope
      (same process lifetime)
    end note
```

That note is the heuristic's real boundary, and it is a property of the platform rather than a bug in the plugin: `shouldShowRequestPermissionRationale` returns `false` both for "never asked" and for "permanently denied", so the adapter needs one extra bit to tell them apart, and the only bit available is process memory. `hasEverRequested` is a `MutableSet<String>` on the plugin instance with no persistence, so after the process is killed and relaunched a permanently-denied scope whose rationale is `false` reads as `undetermined` until the app requests it again — at which point the OS silently refuses, the callback fires, and the scope becomes `permanentlyDenied` for the remainder of that process. The same applies to any check performed while `activity` is `null`, since the rationale signal collapses to `false` without an activity.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L58-L62), [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L294-L308)

One architectural consequence deserves an explicit callout because the package changelog phrases it as "permanently-denied scopes route to openSettings instead of re-prompting": the **routing** is not implemented in Kotlin. `requestAll` has no rationale pre-check, so a request for a permanently-denied scope still enters `toRequest` and still calls `ActivityCompat.requestPermissions`; the OS simply declines to show a dialog and answers immediately with a denial, which the listener then classifies as `permanentlyDenied`. The no-auto-prompt requirement (FR-005) is satisfied at the **contract** level — the status is reported so the caller can decide to route to Settings — while the visible behavior is enforced by the OS swallowing the dialog rather than by the plugin short-circuiting.
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L311-L344), [spec.md](specs/001-permission-port/spec.md#L17-L17), [CHANGELOG.md](packages/zuraffa_permissions_android/CHANGELOG.md#L40-L48)

## Opening Settings and the Toolchain Envelope

`openSettings` is the escape hatch the `permanentlyDenied` verdict points at, and it is the only method whose failure is a boolean rather than a status: it returns `false` immediately when no activity is attached, otherwise it launches `ACTION_APPLICATION_DETAILS_SETTINGS` for the current package with `FLAG_ACTIVITY_NEW_TASK` and reports whether the intent started without throwing. The Dart side maps that boolean straight through, so a `false` means "could not launch", never "denied".
Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L383-L396), [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L43-L44)

| Build parameter | Value | Consequence for the adapter |
| --- | --- | --- |
| `minSdk` | 23 | pre-M install-time branch is dead code |
| `compileSdk` | 35 | `POST_NOTIFICATIONS` and scoped-storage branches compile |
| Kotlin / AGP | 2.1.0 / 8.7.3 | plugin is a `com.android.library` + `kotlin-android` module |
| Java / jvmTarget | 17 | bytecode target for the plugin |
| Runtime permission APIs | `androidx.core` (`ActivityCompat`, `ContextCompat`) | no direct `Activity` API 23+ calls |

Verification for this member is intentionally thinner than for the Dart packages: CI runs `flutter pub get`, `flutter analyze`, and a publish dry-run for `zuraffa_permissions_android`, and the test step is a no-op because the package has no `test/` directory — the workflow comment states the gap explicitly and instructs not to invent tests to fill it. Behavioral confidence therefore comes from the Dart-side suites, the parity work, and real-device cycles recorded in the spec artifacts rather than from Kotlin unit tests.
Sources: [build.gradle](packages/zuraffa_permissions_android/android/build.gradle#L1-L46), [test.yml](.github/workflows/test.yml#L54-L92)

## Invariants to Preserve When Touching This Adapter

| Invariant | Where it lives | Breaks if violated |
| --- | --- | --- |
| One in-flight batch (`pendingRequestResult` is singular) | plugin fields | a concurrent request silently loses the first caller's result |
| Scope granted only when *all* mapped permissions granted | result listener + `checkScope` | composite scopes report granted on partial grants |
| Empty permission list is overloaded by scope id + SDK | `checkAll` / `requestAll` | `photos`/`tracking` flip to granted, or storage stops being granted-by-construction |
| `hasEverRequested` is process-memory only | plugin field | persisted state would change the undetermined/permanentlyDenied boundary |
| Request code sentinel `40771` | companion + listener | foreign callbacks get consumed or own callbacks get ignored |
| Wire strings are lowercase-camel and mirrored | Kotlin companion + `PermissionWireStatus` | Dart mapper degrades the status to `undetermined` |

Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L41-L62), [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L128-L187), [method_channel_permission_adapter.dart](packages/zuraffa_permissions_platform_interface/lib/src/method_channel_permission_adapter.dart#L46-L61)

## Where to Go Next

For the shared contract this plugin plugs into, read [The Wire Protocol: Platform Interface, MethodChannel, and Status Bridging](13-the-wire-protocol-platform-interface-methodchannel-and-status-bridging); for how `registerWith()` becomes the default port, see [Federated Registration: From registerWith() to the Default Port](12-federated-registration-from-registerwith-to-the-default-port). The status values produced here are consumed by the request state machine in [Status Taxonomy and the Request State Machine](15-status-taxonomy-and-the-request-state-machine), and the scope ids in the mapping table are defined in [The Eleven Built-in Scopes and Registering Custom Ones](4-the-eleven-built-in-scopes-and-registering-custom-ones). To see how the Apple adapters solve the same problems differently, continue with [iOS Adapter: AVFoundation, Photos, Notifications, Location, and Escalation](20-ios-adapter-avfoundation-photos-notifications-location-and-escalation) and [macOS Adapter: Desktop Parity and the Silent-Deny Contract](21-macos-adapter-desktop-parity-and-the-silent-deny-contract), then [Parity Testing Native Behavior at the Source Level](22-parity-testing-native-behavior-at-the-source-level) for how source-level parity is asserted across the three.