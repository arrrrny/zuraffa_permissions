This page takes a Flutter app from zero to a working permission round-trip: add the packages, declare the native prerequisites, wire the service once at startup, request a single scope, and route the user to the OS settings page when the system has already said "no forever." Everything here uses the public API surface of the app-facing package `zuraffa_permissions` — the pure-Dart `PermissionService`, the `PermissionPort` contract, and the typed `PermissionStatus` enum. Deeper treatment of the outcome matrix, the full scope catalogue, adapter selection, and the example app lives on the pages linked at the bottom.

Sources: [zuraffa_permissions.dart](packages/zuraffa_permissions/lib/zuraffa_permissions.dart#L1-L26), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L58-L97)

## What You Will Have at the End

A single `PermissionService` instance that answers three questions — `check(scope)`, `request(scope)`, `openSettings()` — against the real operating system on Android, iOS, and macOS, and against an in-memory state machine everywhere else (tests, previews, desktop web). The **port** you program against never changes; only the adapter behind it does. That is the whole design in one sentence, and it is why the quick start is five steps long regardless of how many platforms you ship.

Sources: [permission_port.dart](packages/zuraffa_permissions/lib/src/domain/permission/permission_port.dart#L4-L24), [README.md](packages/zuraffa_permissions/README.md#L16-L22)

| Prerequisite | Requirement |
| --- | --- |
| Flutter app | A Flutter project (the adapters are federated plugins) |
| Dart SDK | `^3.11.0` for the app-facing package |
| Shared version | All five packages ship one fleet version — currently `7.6.1` |
| State management | None required; `GetIt` is only needed if you want the DI seam |

Sources: [pubspec.yaml](packages/zuraffa_permissions/pubspec.yaml#L1-L13), [pubspec.yaml](packages/zuraffa_permissions_platform_interface/pubspec.yaml#L1-L6), [README.md](README.md#L90-L98)

```mermaid
flowchart TD
    A[Add zuraffa_permissions + adapter] --> B[Declare native requirements]
    B --> C[registerPermissionDependencies before runApp]
    C --> D{request scope}
    D -->|granted| E[Use the capability]
    D -->|denied / undetermined| F[Ask again later from a gesture]
    D -->|permanentlyDenied| G[openSettings]
    D -->|limited / restricted| H[Handle the reduced capability]
```

## Step 1 — Add the Dependencies

Add the app-facing package plus **explicitly** the platform adapter for each target OS. There is no plugin endorsement in this package: it is pure Dart, so Flutter will not auto-select an implementation for you, and the platform interface arrives transitively with the app-facing package.

```yaml
dependencies:
  zuraffa_permissions: ^7.6.1
  zuraffa_permissions_android: ^7.6.1   # plus _ios / _macos as needed
```

| Package | Add it when you ship to | What it brings |
| --- | --- | --- |
| `zuraffa_permissions` | Always | `PermissionPort`, `PermissionService`, 11 built-in scopes, RBAC layer |
| `zuraffa_permissions_platform_interface` | Never by hand | MethodChannel protocol; pulled in transitively |
| `zuraffa_permissions_android` | Android | Kotlin plugin over `ActivityCompat` runtime prompts |
| `zuraffa_permissions_ios` | iOS | AVFoundation, Photos, UNUserNotificationCenter, CoreLocation, Contacts, EventKit, LocalAuthentication |
| `zuraffa_permissions_macos` | macOS | AppKit / NSWorkspace, UserNotifications, LocalAuthentication, Contacts, EventKit |

Sources: [README.md](README.md#L34-L58), [pubspec.yaml](packages/zuraffa_permissions/pubspec.yaml#L1-L13), [example/pubspec.yaml](packages/zuraffa_permissions/example/pubspec.yaml#L30-L43)

## Step 2 — Declare the Native Requirements

The Android plugin already declares the permissions it can request in its own manifest, so the mapping resolves even when only the plugin is present — but an app that uses a capability should still declare it, because Play policy and the OS both key off the app's manifest. On Apple platforms the OS refuses to prompt without a usage-description string, so the `Info.plist` entry is mandatory, not optional.

| Platform | File | What to add |
| --- | --- | --- |
| Android | `android/app/src/main/AndroidManifest.xml` | `<uses-permission>` for the capabilities you request (camera, location, calendar, …) |
| iOS | `ios/Runner/Info.plist` | `NSCameraUsageDescription`, `NSMicrophoneUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSLocationWhenInUseUsageDescription`, … |
| macOS | `macos/Runner/*.entitlements` + `Info.plist` | Sandbox entitlements for the capability, plus the matching usage description |

The example app shows the minimum shape: a single `NSLocationWhenInUseUsageDescription` in `Info.plist`, and no extra manifest entries on Android because the plugin's manifest covers the mapping.

Sources: [AndroidManifest.xml](packages/zuraffa_permissions_android/android/src/main/AndroidManifest.xml#L1-L22), [Info.plist](packages/zuraffa_permissions/example/ios/Runner/Info.plist#L69-L70), [AndroidManifest.xml](packages/zuraffa_permissions/example/android/app/src/main/AndroidManifest.xml#L1-L33), [DebugProfile.entitlements](packages/zuraffa_permissions/example/macos/Runner/DebugProfile.entitlements#L1-L12)

## Step 3 — Wire the Service Once at Startup

Call `registerPermissionDependencies` before `runApp`. It registers the port, the scope registry, the service, and the permission-scope repository onto `GetIt`, and it resolves the **real** adapter when a federated platform package has registered its port factory during plugin registration. If no platform package is present, the same call yields the pure-Dart in-memory adapter — which is exactly what makes the identical code testable without a device.

```dart
import 'package:flutter/material.dart';
import 'package:zuraffa/zuraffa.dart' show GetIt;
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

void main() {
  registerPermissionDependencies(GetIt.instance);
  runApp(const MyApp());
}

final permissions = GetIt.instance<PermissionService>();
```

Each platform package installs that factory from its own `registerWith()`, which Flutter invokes at app start; the factory is consumed lazily the first time a `PermissionPort` is resolved.

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L99-L152), [zuraffa_permissions_android.dart](packages/zuraffa_permissions_android/lib/zuraffa_permissions_android.dart#L4-L13), [zuraffa_permissions_ios.dart](packages/zuraffa_permissions_ios/lib/zuraffa_permissions_ios.dart#L4-L13), [example/main.dart](packages/zuraffa_permissions/example/lib/main.dart#L7-L21)

## Step 4 — Request a Permission

`request` returns a `PermissionRequestResult` carrying the `scope`, the resolved `status`, and a `requestedAt` timestamp. Only an `undetermined` scope prompts; every other status is returned unchanged, and `permanentlyDenied` is returned **without** re-prompting because the OS would not show a dialog anyway. An unregistered scope id is a typed `unknown_scope` error rather than a silent success, so a typo in your own wiring fails at the first call.

```dart
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

Future<void> openCamera(PermissionService permissions) async {
  final result = await permissions.request('camera');

  switch (result.status) {
    case PermissionStatus.granted:
      startCamera();
    case PermissionStatus.permanentlyDenied:
      await permissions.openSettings();
    case PermissionStatus.denied:
    case PermissionStatus.undetermined:
      promptAgainLater(); // next user gesture
    case PermissionStatus.limited:
    case PermissionStatus.restricted:
      startCamera(reduced: true);
  }
}
```

```mermaid
flowchart LR
    R[request scope] --> S{current status}
    S -->|undetermined| P[Show OS prompt]
    P --> R2[Outcome status]
    S -->|granted / denied| R2
    S -->|limited / restricted| R2
    S -->|permanentlyDenied| N[No prompt]
    N --> O[Caller opens settings]
```

Sources: [permission_port.dart](packages/zuraffa_permissions/lib/src/domain/permission/permission_port.dart#L10-L23), [permission_request_result.dart](packages/zuraffa_permissions/lib/src/domain/entities/permission_request_result/permission_request_result.dart#L10-L16), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L77-L90), [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L46-L76)

## Step 5 — Open Settings When the OS Has Decided

`openSettings()` returns a `bool`: whether the settings surface could be launched at all. Treat `false` as "nothing to open" and keep the in-app fallback path. Where it lands is platform-specific, which matters for the copy you show the user.

| Platform | Destination | Notes |
| --- | --- | --- |
| Android | App details page (`ACTION_APPLICATION_DETAILS_SETTINGS`) | Returns `false` when no Activity is attached |
| iOS | The app's own settings page (`UIApplication.openSettingsURLString`) | Guarded by `canOpenURL` |
| macOS | System Settings → Notifications pane | Camera and location are unsupported on this surface |
| No adapter registered | Nothing | The default platform reports `false` |

Sources: [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L383-L396), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Sources/zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift#L383-L385), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L325-L330), [permission_platform_interface.dart](packages/zuraffa_permissions_platform_interface/lib/src/permission_platform_interface.dart#L56-L73)

## Verify It Works

Start with the pure-Dart path, which needs no device and proves your wiring before the OS gets involved: force a status onto the in-memory adapter, then read it back through the same `PermissionService` API your production code uses.

```dart
final adapter = InMemoryPermissionAdapter()..grant('camera');
final permissions = PermissionService(port: adapter);

await permissions.check('camera');    // PermissionStatus.granted
await permissions.openSettings();      // true (adapter default)
```

Then run on a real target and confirm the adapter actually changed. The example app prints the resolved port type on its live panel, so `port: MethodChannelPermissionAdapter` means the native stack answered, while `port: InMemoryPermissionAdapter` means the fallback did.

| Observation | Meaning |
| --- | --- |
| `port: MethodChannelPermissionAdapter` | A federated adapter registered; requests hit the OS |
| `port: InMemoryPermissionAdapter` on a phone | The adapter dependency is missing from `pubspec.yaml` |
| `biometrics` is never `undetermined` | The native plugin answered over the channel |
| `Open Settings` button appears only at `permanentlyDenied` | The intended escalation gate is wired |

Sources: [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L5-L38), [live_permission_panel.dart](packages/zuraffa_permissions/example/lib/src/live_permission_panel.dart#L94-L100), [integration_test/permission_test.dart](packages/zuraffa_permissions/example/integration_test/permission_test.dart#L36-L60), [live_permission_panel.dart](packages/zuraffa_permissions/example/lib/src/live_permission_panel.dart#L146-L158)

## Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| `ZuraffaPlatformException: unknown_scope` | The scope id is not in the registry | Use a built-in id verbatim — ids are case-sensitive (`locationWhenInUse`, not `location_when_in_use`) |
| `ZuraffaPlatformException: duplicate_scope` | A custom scope reuses a built-in id | Rename the custom scope; duplicates are rejected by design |
| Everything stays `undetermined` on a real device | No platform adapter in the dependency graph | Add `zuraffa_permissions_android` / `_ios` / `_macos` |
| `openSettings()` returns `false` | No launchable settings surface (no Activity, or nothing registered) | Handle `false`; do not assume the user left the app |
| `storage` reports `granted` on Android 11+ | Scoped storage needs no runtime permission there | Expected; do not gate on it |
| `notifications` reports `granted` below API 33 | Notifications need no runtime permission pre-13 | Expected |
| `photos` or `tracking` reports `undetermined` on Android | Those scopes have no Android permission mapping | Expected on that platform; branch on the status |
| Camera or location reports `denied` on macOS with no dialog | Desktop silent-deny contract | Route to the Notifications pane, or omit the capability there |
| `limited` on photos | The user granted a subset (Apple Photos) | Treat as a working but reduced grant |

Sources: [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L20-L56), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L80-L90), [built_in_permission_scopes.dart](packages/zuraffa_permissions/lib/src/domain/entities/scopes/built_in_permission_scopes.dart#L30-L44), [ZuraffaPermissionsPlugin.kt](packages/zuraffa_permissions_android/android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt#L193-L269), [README.md](README.md#L65-L73)

## Where to Go Next

You now have the whole loop — install, wire, request, escalate. The natural next reads deepen one layer each: the full outcome flow behind `check` and `request`, the complete scope catalogue including custom registration, how to choose and wire an adapter deliberately, and how to drive the outcome-matrix example app that ships in this repository.

- [Checking and Requesting a Scope: the Full Outcome Flow](3-checking-and-requesting-a-scope-the-full-outcome-flow)
- [The Eleven Built-in Scopes and Registering Custom Ones](4-the-eleven-built-in-scopes-and-registering-custom-ones)
- [Selecting and Wiring a Platform Adapter in an App](5-selecting-and-wiring-a-platform-adapter-in-an-app)
- [Running the Outcome-Matrix Example App](6-running-the-outcome-matrix-example-app)

For the reasoning behind the shape of this API — why the contract is a pure-Dart port and how the federated siblings plug in — continue with [Ports and Adapters: Why the Contract Is Technology-Agnostic](11-ports-and-adapters-why-the-contract-is-technology-agnostic) and [Federated Registration: From registerWith() to the Default Port](12-federated-registration-from-registerwith-to-the-default-port).