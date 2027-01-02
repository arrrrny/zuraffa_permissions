import 'package:zuraffa_core/zuraffa_core.dart';

import '../data/datasources/permission_store/in_memory_permission_store.dart';
import '../domain/entities/permission/permission.dart';
import '../domain/entities/permission_scope/permission_scope.dart';
import '../domain/entities/role/role.dart';
import '../domain/entities/role_permission/role_permission.dart';
import '../domain/entities/user_permission/user_permission.dart';
import '../domain/entities/user_role/user_role.dart';
import '../domain/repositories/permission_repository.dart';
import '../domain/repositories/permission_scope_repository.dart';
import '../domain/repositories/role_permission_repository.dart';
import '../domain/repositories/role_repository.dart';
import '../domain/repositories/user_permission_repository.dart';
import '../domain/repositories/user_role_repository.dart';
import '../domain/usecases/access_control/check_permission_usecase.dart';
import '../domain/usecases/access_control/list_user_permissions_usecase.dart';
import '../domain/usecases/permission/create_permission_usecase.dart';
import '../domain/usecases/permission_scope/create_permission_scope_usecase.dart';
import '../domain/usecases/permission_scope/get_permission_scope_list_usecase.dart';
import '../domain/usecases/permission_scope/get_permission_scope_usecase.dart';
import '../domain/usecases/role/create_role_usecase.dart';
import '../domain/usecases/role_permission/grant_permission_to_role_usecase.dart';
import '../domain/usecases/user_permission/grant_permission_to_user_usecase.dart';
import '../domain/usecases/user_permission/revoke_permission_from_user_usecase.dart';
import '../domain/usecases/user_role/assign_role_to_user_usecase.dart';
import '../domain/usecases/user_role/remove_role_from_user_usecase.dart';
import '../permission_service.dart';

/// The `zuraffa_permissions` composition module (3-phase `ZfaModule`).
///
/// It owns no service locator: every dependency is a constructor-injected
/// port, repository or use case exposed by a typed getter. [start] builds the
/// default wiring (in-memory store + the platform port, if one registered)
/// and [stop] releases it idempotently.
class PermissionsModule extends ZfaModule {
  PermissionsModule({
    PermissionPort? port,
    PermissionScopeRegistry? registry,
    InMemoryPermissionStore? store,
    // Public named args (port/registry/store) are the constructor API; the private
    // fields (_port/_registry/_store) keep them internal behind accessors, so an
    // initializing formal would rename the public parameter — a false positive.
  }) : _port = port, // ignore: prefer_initializing_formals
       // Public named args are the API; the private field keeps it internal (false positive).
       _registry = registry, // ignore: prefer_initializing_formals
       // Public named args are the API; the private field keeps it internal (false positive).
       _store = store; // ignore: prefer_initializing_formals

  final PermissionPort? _port;
  final PermissionScopeRegistry? _registry;
  InMemoryPermissionStore? _store;

  PermissionService? _service;
  PermissionRepository? _permissions;
  PermissionScopeRepository? _permissionScopes;
  RoleRepository? _roles;
  RolePermissionRepository? _rolePermissions;
  UserPermissionRepository? _userPermissions;
  UserRoleRepository? _userRoles;

  bool _started = false;

  @override
  String get id => 'zuraffa_permissions';

  @override
  Set<String> get dependsOn => const <String>{};

  @override
  void registerDescriptors(ZfaTypeRegistry registry) {
    registry
      ..register(Permission.descriptor)
      ..register(PermissionScope.descriptor)
      ..register(Role.descriptor)
      ..register(RolePermission.descriptor)
      ..register(UserPermission.descriptor)
      ..register(UserRole.descriptor);
  }

  @override
  void configure(ZfaBootstrapBuilder builder) {}

  @override
  Future<Result<void, AppFailure>> start(ZfaContext context) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    if (_started) return const Ok(null);

    final store = _store ?? InMemoryPermissionStore();
    _store = store;

    _permissions = InMemoryPermissionDataSource(store);
    _permissionScopes = InMemoryPermissionScopeDataSource(store);
    _roles = InMemoryRoleDataSource(store);
    _rolePermissions = InMemoryRolePermissionDataSource(store);
    _userPermissions = InMemoryUserPermissionDataSource(store);
    _userRoles = InMemoryUserRoleDataSource(store);

    _service = PermissionService(port: _port, registry: _registry);
    _started = true;
    return const Ok(null);
  }

  /// Releases the started stack.
  ///
  /// The constructor dependencies ([_port], [_registry], [_store]) are
  /// configuration, not state: they are kept so a later [start] re-wires with
  /// the same inputs. A port resolved from the process-wide platform registry
  /// is state: it is disposed here and the registry is reset, so the next
  /// start rebuilds it. The typed getters are start-independent by design and
  /// lazily rebuild their stack when read after [stop] — [isStarted] is the
  /// flag that says whether [start] has run.
  @override
  Future<void> stop() async {
    final service = _service;
    _service = null;
    _permissions = null;
    _permissionScopes = null;
    _roles = null;
    _rolePermissions = null;
    _userPermissions = null;
    _userRoles = null;
    _started = false;
    if (service != null && _port == null) {
      // The port came from the process-wide platform registry, so this
      // module owns its release: dispose the platform contract, then forget
      // it so a later start rebuilds it from the registered factory instead
      // of reusing a disposed adapter. Neither call may throw —
      // ZfaModule.stop MUST NOT throw — and a throwing dispose (which the
      // contract forbids, but which can still arrive from a native side)
      // must not skip the reset that releases the registry slot.
      try {
        await service.port.dispose();
      } on Object {
        // ZfaModule.stop must not throw; teardown still resets the registry.
      }
      try {
        await resetPlatformPermissionPort();
      } on Object {
        // The registry was already disposed, or the cached port's dispose
        // threw (the contract forbids that); either way the registry slot
        // is released and the next start rebuilds from the factory.
      }
    }
  }

  /// Whether [start] completed.
  bool get isStarted => _started;

  /// The app-facing permission service (available after [start]).
  PermissionService get service =>
      _service ??
      (_service = PermissionService(port: _port, registry: _registry));

  PermissionRepository get permissions =>
      _permissions ??
      InMemoryPermissionDataSource(_store ??= InMemoryPermissionStore());

  PermissionScopeRepository get permissionScopes =>
      _permissionScopes ??
      InMemoryPermissionScopeDataSource(_store ??= InMemoryPermissionStore());

  RoleRepository get roles =>
      _roles ?? InMemoryRoleDataSource(_store ??= InMemoryPermissionStore());

  RolePermissionRepository get rolePermissions =>
      _rolePermissions ??
      InMemoryRolePermissionDataSource(_store ??= InMemoryPermissionStore());

  UserPermissionRepository get userPermissions =>
      _userPermissions ??
      InMemoryUserPermissionDataSource(_store ??= InMemoryPermissionStore());

  UserRoleRepository get userRoles =>
      _userRoles ??
      InMemoryUserRoleDataSource(_store ??= InMemoryPermissionStore());

  CheckPermissionUseCase get checkPermission =>
      CheckPermissionUseCase(userPermissions, userRoles, rolePermissions);

  ListUserPermissionsUseCase get listUserPermissions =>
      ListUserPermissionsUseCase(
        userPermissions,
        userRoles,
        rolePermissions,
        permissions,
      );

  CreatePermissionUseCase get createPermission =>
      CreatePermissionUseCase(permissions);

  CreatePermissionScopeUseCase get createPermissionScope =>
      CreatePermissionScopeUseCase(permissionScopes);

  GetPermissionScopeUseCase get getPermissionScope =>
      GetPermissionScopeUseCase(permissionScopes);

  GetPermissionScopeListUseCase get getPermissionScopeList =>
      GetPermissionScopeListUseCase(permissionScopes);

  CreateRoleUseCase get createRole => CreateRoleUseCase(roles);

  GrantPermissionToRoleUseCase get grantPermissionToRole =>
      GrantPermissionToRoleUseCase(rolePermissions, roles, permissions);

  GrantPermissionToUserUseCase get grantPermissionToUser =>
      GrantPermissionToUserUseCase(userPermissions, permissions);

  RevokePermissionFromUserUseCase get revokePermissionFromUser =>
      RevokePermissionFromUserUseCase(userPermissions);

  AssignRoleToUserUseCase get assignRoleToUser =>
      AssignRoleToUserUseCase(userRoles, roles);

  RemoveRoleFromUserUseCase get removeRoleFromUser =>
      RemoveRoleFromUserUseCase(userRoles);
}
