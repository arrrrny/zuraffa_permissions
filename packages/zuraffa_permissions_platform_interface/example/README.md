# zuraffa_permissions_platform_interface example

Pure-Dart verification runner exercising `PermissionWireStatus`,
`ZuraffaPermissionsPlatform`, `DefaultZuraffaPermissionsPlatform`, and
`PermissionPlatformConformanceSubject` without any Flutter dependency.

## Run

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart run bin/zuraffa_permissions_platform_interface_example.dart
```

## Requirements Covered

| ID | Feature Area | Public Surface | Assertions |
| -- | ------------ | -------------- | ---------- |
| REQ-04 | Wire status & default fallback | `PermissionWireStatus`, `ZuraffaPermissionsPlatform`, `DefaultZuraffaPermissionsPlatform` | All 6 wire statuses distinct, default returns `undetermined`/`false`, `verifyToken` rejects foreign objects, instance swap & restore |
| REQ-05 | Conformance subject | `PermissionPlatformConformanceSubject` | Default and fake subjects register, return live results, reject cancelled context, report resource count |
