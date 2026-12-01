The outcome-matrix example is the runnable demonstrator for `zuraffa_permissions`: a small Flutter host app that exercises every built-in permission scope through the package's public `PermissionService` API and draws the scope × status matrix on screen. It lives at `packages/zuraffa_permissions/example` — not the top-level `example/` directory, which holds only platform shells and no runnable app. This page takes you from a fresh checkout to a running app, explains what each tab shows, and shows how to verify the app headlessly.

Sources: [README.md](packages/zuraffa_permissions/example/README.md#L1-L14), [README.md](README.md#L108-L110)

## What You Are Running

The app has one screen with two tabs, and both tabs talk to the same public `PermissionService` API; only the adapter behind the port changes. `main()` first calls `registerPermissionDependencies(GetIt.instance)` so the federated platform packages can register their real port factory, then starts `PermissionApp`. The **Matrix** tab creates its own `PermissionService`, while the **Live** tab resolves the `PermissionService` that GetIt registered. That single seam is what lets the same UI demonstrate both "every outcome on demand" and "the real OS flow."

Before reading the diagram: a **port** is the technology-agnostic interface (`PermissionPort`) and an **adapter** is the platform-specific implementation behind it. The diagram below shows how the two tabs diverge only at that boundary.

```mermaid
flowchart TD
    A["main()"] --> B["registerPermissionDependencies(GetIt.instance)"]
    B --> C["GetIt: PermissionService"]
    A --> D["PermissionApp → OutcomeMatrixScreen"]
    D --> E["Matrix tab: PermissionService()"]
    D --> F["Live tab: GetIt.instance&lt;PermissionService&gt;()"]
    E --> G{"Platform port factory registered?"}
    G -->|"Yes — Android / iOS / macOS"| H["Method-channel adapter (cells disabled)"]
    G -->|"No — tests / pure-Dart target"| I["InMemoryPermissionAdapter (cells forceable)"]
    F --> H
    F --> I
```

| Tab | Service source | Backing port | Cells forceable? | What it demonstrates |
| --- | --- | --- | --- | --- |
| **Matrix** | A `PermissionService` created by the tab | The registered platform adapter, or `InMemoryPermissionAdapter` when none registered | Only when the port is the in-memory adapter | Every scope × status outcome, on demand |
| **Live** | The instance `registerPermissionDependencies` registered | The same rule | No — cells are disabled | The real OS permission flow |

Sources: [main.dart](packages/zuraffa_permissions/example/lib/main.dart#L7-L47), [outcome_matrix_screen.dart](packages/zuraffa_permissions/example/lib/src/outcome_matrix_screen.dart#L10-L67), [live_permission_panel.dart](packages/zuraffa_permissions/example/lib/src/live_permission_panel.dart#L7-L29), [matrix_controller.dart](packages/zuraffa_permissions/example/lib/src/matrix_controller.dart#L39-L53), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L66-L75)

## Prerequisites

You need the Flutter SDK (the example pins Dart `^3.13.1`) and, for the Live tab, a platform toolchain plus a device or simulator. The Matrix tab needs none of that when it resolves the in-memory port: it is pure Dart behind the interface, so it runs anywhere Flutter runs, including headless widget tests. The example declares the app-facing package plus all federated siblings, so one `flutter pub get` resolves the whole stack.

| Requirement | Needed for | Why |
| --- | --- | --- |
| Flutter SDK with Dart `^3.13.1` | Everything | The example's `environment.sdk` constraint |
| Android SDK / device | Live tab on Android | The method-channel adapter needs a real OS |
| Xcode / iOS device or simulator | Live tab on iOS | The method-channel adapter needs a real OS |
| macOS toolchain | Live tab on macOS | The desktop parity adapter |
| Nothing extra | Matrix tab with the in-memory port | No platform channel is involved |

Sources: [pubspec.yaml](packages/zuraffa_permissions/example/pubspec.yaml#L19-L43), [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L5-L15), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L99-L118)

## Step 1 — Fetch the Dependencies

Open a terminal in the example directory and resolve packages. The example is a normal Flutter application package (`publish_to: 'none'`), so the command is the standard `flutter pub get`; it pulls `zuraffa`, `get_it`, the app-facing `zuraffa_permissions`, and the three federated siblings at the same fleet version.

```bash
cd packages/zuraffa_permissions/example
flutter pub get
```

Sources: [pubspec.yaml](packages/zuraffa_permissions/example/pubspec.yaml#L1-L58)

## Step 2 — Launch the App

Run the app from the same directory. `flutter run` picks the connected device; pass `-d <device>` to choose one explicitly. The app boots to the outcome-matrix home with the **Matrix** tab selected, and the controller immediately checks every scope so the grid and the flow log start populated.

```bash
flutter run                 # auto-select a connected device
flutter run -d macos        # desktop
flutter run -d pixel_7      # Android emulator
```

```mermaid
flowchart TD
    A["flutter run"] --> B{"Which device?"}
    B -->|"Android / iOS / macOS"| C["Live tab: federated method-channel adapter"]
    B -->|"Any other target"| D["Live tab: pure-Dart in-memory fallback"]
    B -->|"Always"| E["Matrix tab: in-memory simulator when no factory registered"]
    C --> F["Real OS prompts and settings"]
    D --> G["Forced outcomes, no OS"]
    E --> G
```

The top-level `example/` directory is not the app: it contains only `android/`, `ios/`, and `macos/` shells. Always run from `packages/zuraffa_permissions/example`.

Sources: [README.md](packages/zuraffa_permissions/example/README.md#L14-L14), [outcome_matrix_screen.dart](packages/zuraffa_permissions/example/lib/src/outcome_matrix_screen.dart#L28-L37), [README.md](README.md#L108-L110)

## Step 3 — Drive the Matrix Tab

The Matrix tab is the simulator surface. It renders one row per registered scope and one column per `PermissionStatus`, in enum order — eleven built-in scopes × six statuses = **66 cells**. Tapping a cell calls `MatrixController.forceStatus`, which writes through the in-memory adapter's `setStatus` seam; the row's status chip and the active-cell dot move to that column, and a `forced` event is appended to the flow log. The mode chip at the top is the source of truth for which port is live: `simulator: in-memory adapter` when cells are forceable, `live port (cells disabled)` when the tab resolved a platform adapter.

```mermaid
flowchart LR
    A["Tap a scope × status cell"] --> B["MatrixController.forceStatus(scopeId, status)"]
    B --> C["InMemoryPermissionAdapter.setStatus(scopeId, status)"]
    C --> D["Status chip + active-cell dot update"]
    D --> E["FlowEvent(kind: forced, from → to) appended"]
```

| Status | Color | Icon | Meaning in the simulator |
| --- | --- | --- | --- |
| `granted` | Green | check circle | The scope is allowed |
| `denied` | Orange | cancel | The scope is refused but can be asked again |
| `permanentlyDenied` | Red | block | The scope will not re-prompt; route to settings |
| `undetermined` | Blue-grey | help | No decision yet — the default on boot |
| `restricted` | Deep purple | lock | The OS restricts the scope |
| `limited` | Teal | focus | A partial grant (for example, limited photos) |

Sources: [matrix_grid.dart](packages/zuraffa_permissions/example/lib/src/matrix_grid.dart#L7-L49), [matrix_controller.dart](packages/zuraffa_permissions/example/lib/src/matrix_controller.dart#L101-L119), [status_theme.dart](packages/zuraffa_permissions/example/lib/src/status_theme.dart#L4-L23), [outcome_matrix_screen.dart](packages/zuraffa_permissions/example/lib/src/outcome_matrix_screen.dart#L99-L114)

### The per-scope flow tile

Below the grid, each scope gets a flow tile with its description, its current status, and the actions that make the permission flow visible. **Check** re-reads the port without prompting; **Request** calls the real `PermissionService.request`; **Open Settings** appears only while the scope is `permanentlyDenied`, because that is the one status that must not re-prompt. The tile reports the settings launch result in a snackbar (`Settings opened` or `Settings unavailable`).

| Action | Calls | What you observe |
| --- | --- | --- |
| **Check** | `service.check(scopeId)` | Status chip refreshes; `check <scope> → <status>` in the log |
| **Request** | `service.request(scopeId)` | Undetermined resolves the prompt; decided statuses return unchanged; `request <scope>: <from> → <to>` in the log |
| **Open Settings** | `service.openSettings()` | Only when `permanentlyDenied`; snackbar reports the launch; `openSettings: launched` in the log |

Sources: [scope_flow_tile.dart](packages/zuraffa_permissions/example/lib/src/scope_flow_tile.dart#L7-L107), [matrix_controller.dart](packages/zuraffa_permissions/example/lib/src/matrix_controller.dart#L83-L153)

### The flow log

The flow log is the transition record: every check, forced status, request, and settings launch is appended chronologically with its `from → to` statuses, for example `request camera: undetermined → denied`. The view renders only the newest 50 entries so a long session cannot grow the widget tree without bound, while the controller keeps the full history.

Sources: [flow_log_view.dart](packages/zuraffa_permissions/example/lib/src/flow_log_view.dart#L5-L65), [matrix_controller.dart](packages/zuraffa_permissions/example/lib/src/matrix_controller.dart#L8-L37)

## Step 4 — Drive the Live Tab

The Live tab runs the same public API against the GetIt-registered stack. Its header chip prints the resolved port's runtime type, so you can see at a glance whether the method-channel adapter answered or the pure-Dart fallback did. Each scope card offers the same Check / Request / Open Settings actions, and requests hit the real OS. On Android the plugin manifest already declares the permissions it maps; on iOS the example's `Info.plist` declares only `NSLocationWhenInUseUsageDescription`, so exercising other scopes on a real iPhone requires adding the matching usage descriptions first.

| Platform | What the Live tab uses | Declaration status in this checkout |
| --- | --- | --- |
| Android | `zuraffa_permissions_android` method channel | Plugin manifest declares camera, microphone, location, storage, contacts, calendar, notifications, biometrics |
| iOS | `zuraffa_permissions_ios` method channel | Only `NSLocationWhenInUseUsageDescription` is present |
| macOS | `zuraffa_permissions_macos` method channel | No usage-description keys in the example `Info.plist` |
| Other | Pure-Dart `InMemoryPermissionAdapter` fallback | No platform declaration needed |

Sources: [live_permission_panel.dart](packages/zuraffa_permissions/example/lib/src/live_permission_panel.dart#L7-L104), [permission_service.dart](packages/zuraffa_permissions/lib/src/permission_service.dart#L99-L152), [AndroidManifest.xml](packages/zuraffa_permissions_android/android/src/main/AndroidManifest.xml#L7-L20), [Info.plist](packages/zuraffa_permissions/example/ios/Runner/Info.plist#L69-L70)

## Step 5 — Verify It Headlessly

You do not need a device to prove the app works. The example ships a headless widget suite that drives the real `PermissionApp` root through the real `PermissionService` API, plus one inherited baseline test for the GetIt wiring — 22 tests in total. CI runs exactly this suite from the example directory with `flutter test --concurrency=2`.

| Command | Purpose |
| --- | --- |
| `flutter analyze` | Static analysis of the example package |
| `flutter test` | Full headless suite (22 tests) |
| `flutter test test/outcome_matrix_test.dart` | Only the outcome-matrix suite |
| `flutter test --name "the permanently denied path routes to settings"` | One acceptance test by name |
| `flutter test --coverage` | Coverage report |

The `integration_test/` directory is the on-device half: `permission_test.dart` proves the native plugin is live and the method channel round-trips without popping dialogs, while `location_request_test.dart` is an interactive physical-iPhone test that taps the real location prompt. Neither runs in CI.

Sources: [test-list.md](specs/007-example-app-outcome-matrix/tdd/test-list.md#L20-L26), [verification.md](specs/007-example-app-outcome-matrix/tdd/verification.md#L17-L18), [test.yml](.github/workflows/test.yml#L110-L136), [widget_test.dart](packages/zuraffa_permissions/example/test/widget_test.dart#L7-L18), [permission_test.dart](packages/zuraffa_permissions/example/integration_test/permission_test.dart#L7-L23), [location_request_test.dart](packages/zuraffa_permissions/example/integration_test/location_request_test.dart#L7-L21)

## Troubleshooting

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| The Live tab shows `port: InMemoryPermissionAdapter` on a real device | No federated platform package registered its port factory | Run on Android/iOS/macOS with the sibling packages resolved; check the platform package's `registerWith()` |
| Matrix cells do not respond to taps | The tab resolved a platform port, so forcing is disabled | Read the mode chip: `live port (cells disabled)` means the grid is display-only; the in-memory simulator appears when no factory is registered |
| `Open Settings` reports `Settings unavailable` | The in-memory adapter's `settingsLaunchable` is false, or the OS refused to launch | In the simulator, set `settingsLaunchable` back to true; on device, verify the platform can open settings |
| iOS app crashes when requesting a non-location scope | Missing `*UsageDescription` in `Info.plist` | Add the matching key before requesting that scope on a real device |
| `flutter pub get` cannot resolve the fleet | You are not in the example directory, or the version constraints do not match the checkout | Run from `packages/zuraffa_permissions/example` and use the repo's pinned fleet version |
| A widget test fails to find a cell | The test surface is too small for the 11 × 6 grid | Use a large test surface (the suite sets 1200 × 3000) |

Sources: [live_permission_panel.dart](packages/zuraffa_permissions/example/lib/src/live_permission_panel.dart#L94-L100), [matrix_controller.dart](packages/zuraffa_permissions/example/lib/src/matrix_controller.dart#L73-L81), [in_memory_permission_adapter.dart](packages/zuraffa_permissions/lib/src/data/permission/in_memory_permission_adapter.dart#L22-L23), [scope_flow_tile.dart](packages/zuraffa_permissions/example/lib/src/scope_flow_tile.dart#L82-L96), [location_request_test.dart](packages/zuraffa_permissions/example/integration_test/location_request_test.dart#L20-L21)

## Where to Go Next

Now that the app is running, the natural next step is to read the request flow in detail, then the scope catalogue, then how to wire a platform adapter into your own app. If you want to understand why the simulator tab can force outcomes the OS never would, the ports-and-adapters page explains the seam; if you want to see how the suite is organised, the test-strategy page covers the in-memory doubles and device integration tests.

- [Checking and Requesting a Scope: the Full Outcome Flow](3-checking-and-requesting-a-scope-the-full-outcome-flow)
- [The Eleven Built-in Scopes and Registering Custom Ones](4-the-eleven-built-in-scopes-and-registering-custom-ones)
- [Selecting and Wiring a Platform Adapter in an App](5-selecting-and-wiring-a-platform-adapter-in-an-app)
- [Ports and Adapters: Why the Contract Is Technology-Agnostic](11-ports-and-adapters-why-the-contract-is-technology-agnostic)
- [Test Strategy: In-Memory Doubles, Widget Tests, and Device Integration Tests](23-test-strategy-in-memory-doubles-widget-tests-and-device-integration-tests)
- [Spec-Driven Development: Specs, Tasks, and TDD Records](9-spec-driven-development-specs-tasks-and-tdd-records)