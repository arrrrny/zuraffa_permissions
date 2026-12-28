# zuraffa_permissions_android example

Headless offline verification suite for `ZuraffaPermissionsAndroid` using
`TestDefaultBinaryMessengerBinding` on `MethodChannel('zuraffa_permissions')`.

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
| REQ-06 | Android adapter registration | `ZuraffaPermissionsAndroid` | `registerWith()` binds `MethodChannel('zuraffa_permissions')`, forwards `checkPermissions`/`requestPermissions`/`openSettings`, normalizes nulls, maps `PlatformException`, supports re-registration after reset |
