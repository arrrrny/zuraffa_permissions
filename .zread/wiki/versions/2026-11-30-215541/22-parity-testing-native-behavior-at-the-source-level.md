This page explains a single, deliberately unusual testing technique in this repository: **verifying native (Swift) behavior by reading the native source as text from ordinary Dart tests**. It exists because the federated adapters carry real platform logic that the shared CI pool can never execute, yet the behavior those adapters must preserve is a hard contract. The page covers the constraint that forces the technique, the three distinct parity surfaces it produces, the anatomy of a source-level assertion, and the boundary between what source-level parity proves and what still requires a device. It is a companion to the adapter deep-dives — [Android Adapter](19-android-adapter-manifest-mapping-batch-requests-and-permanent-denial-detection), [iOS Adapter](20-ios-adapter-avfoundation-photos-notifications-location-and-escalation), and [macOS Adapter](21-macos-adapter-desktop-parity-and-the-silent-deny-contract) — and it does not re-explain their internals.

## The Constraint That Shapes the Technique

The decisive fact is infrastructural, not stylistic. CI runs a **single `ubuntu-latest` lane**, and the workflow comment is explicit that nothing in the suite is platform-conditional — the adapters' Dart tests mock the method channel — so an `ubuntu` + `macos` matrix "would buy nothing here." A consequence follows immediately: there is **no macOS or iOS test harness on the shared host**, and therefore no way to compile the Swift plugin, launch a simulator, or observe a real `UNUserNotificationCenter` prompt during a CI run. The native behavior that the package exists to guarantee is, at CI time, unexecutable.

Sources: [test.yml](.github/workflows/test.yml#L6-L15)

The repository's response is to move the verification *up one level of abstraction* — from executing native code to asserting on native source. The macOS parity suite names this the **"read-the-source reach"** and states the rationale directly: because the shared pool host has no macOS test harness, the native rules are pinned at source level, using the same reach the SPM contract suite already uses. The technique is pure file I/O plus string matching: a Dart test opens the `.swift` file, slices out the function it cares about, and asserts that certain tokens are present and certain forbidden tokens are absent. None of that needs a Swift toolchain, so it runs unchanged on the ubuntu lane.

Sources: [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L5-L23)

This is not a shortcut taken for convenience; it is a **contract-preservation strategy** driven by an adoption event. The adopting app (zik_zak) was running a bespoke `com.zikzak.app/permissions` method channel on macOS and agreed to retire it only if this package reproduced its behavior with zero change. The app's own provider and native plugin therefore *are* the specification, and the parity tests pin this package's Swift source against that specification token by token.

Sources: [spec.md](specs/014-macos-notification-parity/spec.md#L18-L26)

## Three Parity Surfaces

Source-level parity in this repository is not one test but three, each pinning a different class of contract. The diagram below shows how a single Dart test process reaches into the native tree and what each suite asserts against.

```mermaid
flowchart TD
    subgraph CI["ubuntu-latest CI lane (no Swift toolchain)"]
        T1["taxonomy_parity_test.dart<br/>(pure Dart)"]
        T2["macos_notification_parity_test.dart<br/>(reads .swift as text)"]
        T3["swift_package_manager_test.dart<br/>(ios + macos, reads layout)"]
    end

    subgraph NATIVE["Native source tree (never executed in CI)"]
        S1["PermissionStatus vocabulary<br/>+ InMemoryPermissionAdapter"]
        S2["SwiftZuraffaPermissionsPlugin.swift<br/>(macOS)"]
        S3["Package.swift + podspec<br/>(SPM layout)"]
    end

    T1 -->|"expressibility + FR-005"| S1
    T2 -->|"bodyOf() slice + contains / isNot(contains)"| S2
    T3 -->|"existsSync + contains on manifest"| S3

    T2 -.->|"same read-the-source reach"| T3
```

The three surfaces answer different questions and use different assertion machinery, as the comparison table makes concrete.

| Surface | Suite file | What it pins | Assertion style | Runs on ubuntu |
| --- | --- | --- | --- | --- |
| **Behavioral** | `macos_notification_parity_test.dart` | The macOS notification, openSettings, and silent-deny rules | `contains` / `isNot(contains)` over a sliced function body | Yes (file read) |
| **Taxonomy** | `taxonomy_parity_test.dart` | Every app-mapped status is expressible through `PermissionStatus`; FR-005 no-reprompt | Set membership + round-trip through the in-memory port | Yes (pure Dart) |
| **Structural (SPM)** | `swift_package_manager_test.dart` (×2) | Package.swift exists, sources in SPM layout, legacy `Classes/` gone, podspec builds the same sources | `existsSync` + `contains` on manifest/podspec | Yes (file read) |

Sources: [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L38-L41), [taxonomy_parity_test.dart](packages/zuraffa_permissions/test/taxonomy_parity_test.dart#L54-L95), [swift_package_manager_test.dart](packages/zuraffa_permissions_macos/test/swift_package_manager_test.dart#L15-L59)

## Anatomy of a Source-Level Assertion

The behavioral suite's power comes from one small helper, `bodyOf`, which converts a whole-file string into a single function body that can be asserted on in isolation. It locates the `private func <name>` marker, slices from that declaration to the next `private func ` declaration (or end of file), and then **strips line comments** so that assertions match code rather than prose. The helper also guards itself: it asserts the marker's index is non-negative, so a renamed or deleted function fails loudly instead of silently matching an empty slice.

Sources: [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L25-L36)

Comment stripping is not cosmetic. The macOS plugin is heavily commented — the notification and openSettings sections carry multi-line explanations of the parity contract — and without stripping, a `contains('undetermined')` assertion could be satisfied by a comment that merely mentions the word. By removing `//…` spans before matching, the suite guarantees that a forbidden token is absent from *executable* code, which is exactly the property the contract cares about.

Sources: [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L207-L215)

Every behavioral assertion is therefore one of two shapes, and the discipline of pairing them is what makes the contract tight. A **positive** assertion (`contains`) proves a required code path exists; a **negative** assertion (`isNot(contains)`) proves a forbidden path does not. The table below shows representative pairs from the suite.

| Contract rule | Positive assertion (`contains`) | Negative assertion (`isNot(contains)`) |
| --- | --- | --- |
| Denied stays denied | `.denied` arm resolves to `denied` | the arm must not contain `undetermined` |
| Silent-deny on check | `case "camera", "locationWhenInUse", "locationAlways":` | no `avStatus(for: AVMediaType.video)` on the check path |
| Silent-deny on request | same case arm present | no `requestAV(.video` / `requestLocation(` |
| No dead prompt code | — | no `CLLocationManager`, no `AVMediaType.video` anywhere |
| Unknown scope denies | `default:` arm calls `completion(denied)` | the default arm must not fall back to `undetermined` |

Sources: [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L72-L96), [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L152-L231)

## Behavioral Parity: the macOS Notification Contract

The behavioral suite pins three rule clusters, each traceable to a spec requirement. The **notification scope** cluster asserts that `check` routes through `UNUserNotificationCenter.current().getNotificationSettings`, that `.authorized`/`.provisional`/`.ephemeral` all fold to `granted`, that `.denied` resolves to `denied`, and that `.notDetermined` resolves to `undetermined`. The corresponding Swift is a `switch` over `settings.authorizationStatus` guarded by a `DispatchSemaphore` with a two-second timeout, and the suite's assertions map one-to-one onto its arms.

Sources: [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L43-L70), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L216-L230)

The sharpest rule is the **denied-is-not-undetermined** invariant, and it is pinned with a dedicated test that isolates the `.denied` arm and asserts it contains `denied` and does *not* contain `undetermined`. The reason is behavioral, not semantic tidiness: the adopting app routes a `denied` scope to Settings and an `undetermined` scope back into `request`, so collapsing the two would send the user to the wrong place. The `request` path is pinned to `requestAuthorization` and to the `grantedAccess ? self.granted : self.denied` mapping, matching the plugin's idempotent, prompt-once behavior.

Sources: [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L72-L113), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L232-L241)

The **openSettings** cluster pins the exact destination, not merely that "Settings opens." The suite requires the string `x-apple.systempreferences:com.apple.Notifications-Settings`, forbids the legacy `com.apple.preference.security` pane, and asserts the function returns `NSWorkspace.shared.open(url)` so the port's boolean reflects whether the launch succeeded. This is the one place where the macOS adapter diverges from iOS by design: iOS opens `UIApplication.openSettingsURLString`, while macOS deep-links the Notifications pane specifically, because parity with the app's routing is the contract.

Sources: [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L116-L150), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L327-L334)

The **silent-deny** cluster is the macOS adapter's defining contract: camera and location are unsupported on the desktop surface, so `check` and `request` must report `denied` *without ever raising an OS dialog*. The suite enforces this both positively (the case arm exists in `checkScope` and `requestScope`) and negatively (no `avStatus`/`requestAV`/`requestLocation` probe survives on those paths, and the `CLLocationManager` and `AVMediaType.video` machinery is gone from the file entirely). The unknown-scope default arm is held to the same standard — `completion(denied)`, never `undetermined` — so an unrecognized scope can never accidentally prompt or report a never-decided state.

Sources: [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L152-L231), [SwiftZuraffaPermissionsPlugin.swift](packages/zuraffa_permissions_macos/macos/zuraffa_permissions_macos/Sources/zuraffa_permissions_macos/SwiftZuraffaPermissionsPlugin.swift#L77-L100)

## Taxonomy Parity: Expressibility Across Platforms

The second surface answers a different question: not "does the Swift code say the right thing" but "can the port's type system *express* everything the adopting app maps on any platform." The taxonomy suite enumerates the source statuses the app produces on iOS/Android (via `permission_handler`) and on macOS (via its bespoke channel), and asserts each maps onto a `PermissionStatus` value. The mobile map folds `provisional` into `granted` at the app's own boundary; the macOS map keeps `notDetermined` faithful as `undetermined` while hard-denying non-notification and unknown scopes.

Sources: [taxonomy_parity_test.dart](packages/zuraffa_permissions/test/taxonomy_parity_test.dart#L21-L45)

The suite then proves the vocabulary is not merely present but *round-trippable*: it drives the production `InMemoryPermissionAdapter`, setting each `PermissionStatus` and reading it back through `check`, and separately confirms `PermissionRequestResult` can carry every value. This is the pure-Dart in-memory-fake convention the TDD profile mandates — no mocking library — reused here as the verification seam. The final test pins FR-005: after `permanentlyDeny`, even a prepared `granted` prompt outcome is ignored, `request` returns `permanentlyDenied`, and the status survives unchanged. That no-reprompt guarantee is the foundation the app's settings-routing flow is built on.

Sources: [taxonomy_parity_test.dart](packages/zuraffa_permissions/test/taxonomy_parity_test.dart#L75-L111), [tdd-profile.md](.specify/memory/tdd-profile.md#L41-L45)

The spec records the mapping as a table and names the test file as the executable form of the review, so the document and the suite cannot drift: the six-value vocabulary (`granted`, `denied`, `permanentlyDenied`, `undetermined`, `restricted`, `limited`) travels verbatim as the wire strings on all three platforms, and `PermissionRequestResult` carries each. The one visible refinement the app accepts is `check` reporting `undetermined` for a never-decided notification scope — faithful per FR-1, and folded at the app's boundary if it wants the old label.

Sources: [spec.md](specs/014-macos-notification-parity/spec.md#L49-L76)

## Structural Parity: the SPM Layout Contract

The third surface is the oldest and simplest: a pair of near-identical `swift_package_manager_test.dart` files (one per Apple package) that pin the Swift Package Manager migration. Each asserts that `Package.swift` exists where the Flutter tool probes for it via `pluginSwiftPackageManifestPath`, that the manifest declares the right library name and platform floor (`.iOS("13.0")` / `.macOS("10.15")`, `swift-tools-version: 5.9`), that it depends on the Flutter-injected `FlutterFramework` package, that native sources live under the SPM `Sources/<package>/` layout, that the legacy `Classes/` directory is gone, and that the podspec still builds the same `Sources/**/*` glob for CocoaPods consumers.

Sources: [swift_package_manager_test.dart](packages/zuraffa_permissions_ios/test/swift_package_manager_test.dart#L15-L57), [swift_package_manager_test.dart](packages/zuraffa_permissions_macos/test/swift_package_manager_test.dart#L15-L59)

These structural tests are the template the behavioral suite explicitly cites as "the same read-the-source reach," and they demonstrate the technique's core property: because the assertions are `existsSync` and `contains` over files, they gate the migration on the ubuntu lane with no Swift toolchain. The manifest they check is a real `Package.swift` whose product and target names the tests assert on, so the test and the build definition are locked together.

Sources: [Package.swift](packages/zuraffa_permissions_ios/ios/zuraffa_permissions_ios/Package.swift#L6-L22)

## What Source-Level Parity Proves — and What It Cannot

The technique's honesty lies in its narrowness. A `contains` assertion proves a token is present in source; it does **not** prove the code compiles, that the framework call succeeds at runtime, or that the OS returns the expected status on a real device. The suite is explicit that it pins rules "verbatim from the adopting app's behavior" and that the file is "single-class, uniformly indented" — the slicing is *close enough for contract assertions*, not a parser. This is a characterization of intent, not a behavioral proof.

Sources: [macos_notification_parity_test.dart](packages/zuraffa_permissions_macos/test/macos_notification_parity_test.dart#L10-L36)

The complementary evidence lives elsewhere and is deliberately kept out of CI. The `example/integration_test/` suites (`permission_test.dart`, `location_request_test.dart`) are the on-device evidence, and the outcome-matrix demonstrator's simulator tab forces all 66 scope × status combinations through the in-memory seam so that even states a real OS would never hand on demand are observable. Source-level parity guarantees the *contract text* is preserved; device tests and the outcome matrix supply the *runtime* confirmation. The two are layered, not redundant.

Sources: [spec.md](specs/007-example-app-outcome-matrix/spec.md#L13-L18), [outcome_matrix_test.dart](packages/zuraffa_permissions/example/test/outcome_matrix_test.dart#L8-L13)

There is also a structural reason the Apple packages carry source-level tests at all rather than live behavioral ones: the TDD profile notes that the federated packages historically declared `flutter_test` yet shipped no `test/` directory, and that changes there need characterization tests first. The parity and SPM suites are exactly that characterization layer — the first tests to give the native packages a green, ubuntu-runnable bar.

Sources: [tdd-profile.md](.specify/memory/tdd-profile.md#L86-L91)

## Where to Go Next

To understand the native code these tests pin, read the adapter deep-dives: [macOS Adapter: Desktop Parity and the Silent-Deny Contract](21-macos-adapter-desktop-parity-and-the-silent-deny-contract) and [iOS Adapter: AVFoundation, Photos, Notifications, Location, and Escalation](20-ios-adapter-avfoundation-photos-notifications-location-and-escalation). For the wire vocabulary the taxonomy suite maps onto, see [The Wire Protocol: Platform Interface, MethodChannel, and Status Bridging](13-the-wire-protocol-platform-interface-methodchannel-and-status-bridging) and [Status Taxonomy and the Request State Machine](15-status-taxonomy-and-the-request-state-machine). For how these suites fit the broader quality strategy — in-memory doubles, widget tests, and device integration tests — continue to [Test Strategy: In-Memory Doubles, Widget Tests, and Device Integration Tests](23-test-strategy-in-memory-doubles-widget-tests-and-device-integration-tests), and for the evidence trail that records each cycle, see [Test-First Evidence: Cycle Logs, Mutation Testing, and Verification Records](24-test-first-evidence-cycle-logs-mutation-testing-and-verification-records).