# zuraffa_permissions_macos example

Headless offline verification suite for `ZuraffaPermissionsMacOS` using
`TestDefaultBinaryMessengerBinding` on `MethodChannel('zuraffa_permissions')`.

Note: on macOS desktop, notifications use `UNUserNotificationCenter`, while
`camera`, location scopes, and unknown scopes report `denied` without
prompting.

## Run

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --concurrency=2 test/example_verification_test.dart
```

## Requirements Covered

| ID | Feature Area | Public Surface | Assertions |
| -- | ------------ | -------------- | ---------- |
| REQ-06 | macOS adapter registration | `ZuraffaPermissionsMacOS` | `registerWith()` binds `MethodChannel('zuraffa_permissions')`, verifies notification vs desktop-unsupported scope behavior, normalizes nulls, maps `PlatformException`, supports re-registration after reset |
