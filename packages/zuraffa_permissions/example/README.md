# example

The `zuraffa_permissions` outcome-matrix demonstrator and offline verification
suite exercising the runtime permission API, platform port registry,
`MethodChannelPermissionAdapter`, Zorphy v3 RBAC entities/companions,
in-memory store/data sources, repositories, use cases, and `PermissionsModule`.

- **Matrix tab** — an 11 × 6 scope × status simulator grid backed by the
  package's pure-Dart `InMemoryPermissionAdapter`; tap any cell to place a
  scope in that status, then request it and watch the flow log record the
  transition (check → request → openSettings when permanently denied).
- **Live tab** — the same API against the platform-registered stack, i.e. the
  real method-channel platform adapters on Android, iOS, and macOS.

## Setup & Verification

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --concurrency=2 test/outcome_matrix_test.dart test/widget_test.dart test/example_verification_test.dart
```

Run the interactive app with `flutter run` from this directory.

## Requirements Covered

| ID | Feature Area | Public Surface | Assertions |
| -- | ------------ | -------------- | ---------- |
| REQ-01 | Built-in scopes & outcome matrix | `BuiltInPermissionScopes`, `InMemoryPermissionAdapter`, `PermissionService`, `PermissionScope`, `PermissionStatus`, `PermissionRequestResult` | All 11 scopes transition check → request → openSettings; wire round-trip; cancelled context; widget matrix tests pass |
| REQ-02 | Custom scopes & platform port registry | `PermissionScopeRegistry`, `PermissionPort`, `permissionPlatformPorts`, `registerPlatformPermissionPort`, `resetPlatformPermissionPort`, `clearPlatformPermissionPort`, `defaultPermissionPort` | Custom scope registration, duplicate guard, unknown scope error, register/reset/clear port lifecycle & disposal |
| REQ-03 | `MethodChannelPermissionAdapter` offline | `MethodChannelPermissionAdapter` | All wire statuses + unknown `'provisional'` degrade safely, absent scope, `openSettings`, `PlatformException`/`MissingPluginException` typed errors |
| REQ-07 | Zorphy v3 RBAC entities & companions | `Permission`, `Role`, `PermissionScope`, `PermissionRequestResult`, `UserPermission`, `UserRole`, `RolePermission` + `*Key`, `*KeyField`, `*Fields`, `*Lenses`, `*Patch`, `*MockData`, `*WireFixtures` | JSON/wire round-trip, composite key equality/hashCode, patches, lenses, mock data, wire fixtures |
| REQ-08 | In-memory store & data sources | `InMemoryPermissionStore`, `InMemoryStoreOps`, 5 typed data sources | Store isolation, duplicate conflicts, missing get/delete returns `not_found`, `clear()` |
| REQ-09 | RBAC repositories & `EntityQuery` | 5 repository interfaces, `EntityQuery` | Filtering, `offset`/`limit` paging across all 5 repositories |
| REQ-10 | RBAC use cases & `PermissionsModule` | 9 RBAC use cases + params, `PermissionsModule` | Direct + role-inherited grants, deduplication, revocation precedence, empty-id probes, module start/stop lifecycle |

## Known Gaps & Workarounds

- [arrrrny/zuraffa_permissions#54](https://github.com/arrrrny/zuraffa_permissions/issues/54) —
  `PermissionsModule` exposes `permissionScopes`, `createPermissionScope`,
  `getPermissionScope`, and `getPermissionScopeList` whose return types are
  currently unexported from `package:zuraffa_permissions/zuraffa_permissions.dart`
  (`(non-public)` in `api.txt`). Non-blocking for `REQ-01..REQ-10`.

See `../../EXAMPLE_PLAN.md` Section 6 for the full log.

This example follows the general zuraffa plugin-example contract —
`~/Developer/zuraffa/templates/plugin-example/TEMPLATE.md` (scaffold,
real-driver-first binding, simulator switch, one panel per operation,
verbatim error banner, full-flow widget test, verification checklist).
