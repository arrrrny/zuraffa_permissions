import 'package:test/test.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

/// Issue #54 — `PermissionsModule`'s public getters expose four return types
/// that the public barrel did not export.
///
/// A consumer must be able to type-annotate and inject
/// `PermissionScopeRepository` / `CreatePermissionScopeUseCase` /
/// `GetPermissionScopeUseCase` / `GetPermissionScopeListUseCase` by importing
/// only `package:zuraffa_permissions/zuraffa_permissions.dart` — never an
/// internal `src/` path. This file names all four types in annotations against
/// the barrel alone, so a missing export fails the build here (compile error),
/// and each getter is then asserted to return its annotated type at runtime.
void main() {
  test('PermissionsModule scope getters are typed from the public barrel', () {
    final module = PermissionsModule();

    // Type-level proof: every return type below resolves only through the
    // barrel exports; a missing export is a compile error in this file.
    PermissionScopeRepository scopeRepository() => module.permissionScopes;
    CreatePermissionScopeUseCase createScopeUseCase() =>
        module.createPermissionScope;
    GetPermissionScopeUseCase getScopeUseCase() => module.getPermissionScope;
    GetPermissionScopeListUseCase getScopeListUseCase() =>
        module.getPermissionScopeList;

    expect(scopeRepository(), isA<PermissionScopeRepository>());
    expect(createScopeUseCase(), isA<CreatePermissionScopeUseCase>());
    expect(getScopeUseCase(), isA<GetPermissionScopeUseCase>());
    expect(getScopeListUseCase(), isA<GetPermissionScopeListUseCase>());
  });
}
