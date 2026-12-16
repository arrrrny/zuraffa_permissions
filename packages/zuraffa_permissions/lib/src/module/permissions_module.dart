import 'package:zuraffa_core/zuraffa_core.dart';

import '../data/datasources/permission/permission_datasource.dart';
import '../data/datasources/permission_scope/permission_scope_datasource.dart';
import '../data/datasources/permission_scope/permission_scope_remote_datasource.dart';
import '../data/datasources/permission_store/in_memory_permission_store.dart';
import '../data/datasources/role/role_datasource.dart';
import '../data/datasources/role_permission/role_permission_datasource.dart';
import '../data/datasources/user_permission/user_permission_datasource.dart';
import '../data/datasources/user_role/user_role_datasource.dart';
import '../data/repositories/data_permission_repository.dart';
import '../data/repositories/data_permission_scope_repository.dart';
import '../data/repositories/data_role_permission_repository.dart';
import '../data/repositories/data_role_repository.dart';
import '../data/repositories/data_user_permission_repository.dart';
import '../data/repositories/data_user_role_repository.dart';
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
  }) : _port = port,
       _registry = registry,
       _store = store;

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
    context.throwIfCancelled();
    if (_started) return const Ok(null);

    final store = _store ?? InMemoryPermissionStore();
    _store = store;

    final PermissionDataSource permissionDataSource =
        InMemoryPermissionDataSource(store);
    final PermissionScopeDataSource permissionScopeDataSource =
        PermissionScopeRemoteDataSource();
    final RoleDataSource roleDataSource = InMemoryRoleDataSource(store);
    final RolePermissionDataSource rolePermissionDataSource =
        InMemoryRolePermissionDataSource(store);
    final UserPermissionDataSource userPermissionDataSource =
        InMemoryUserPermissionDataSource(store);
    final UserRoleDataSource userRoleDataSource = InMemoryUserRoleDataSource(
      store,
    );

    _permissions = DataPermissionRepository(permissionDataSource);
    _permissionScopes = DataPermissionScopeRepository(
      permissionScopeDataSource,
    );
    _roles = DataRoleRepository(roleDataSource);
    _rolePermissions = DataRolePermissionRepository(rolePermissionDataSource);
    _userPermissions = DataUserPermissionRepository(userPermissionDataSource);
    _userRoles = DataUserRoleRepository(userRoleDataSource);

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
      // of reusing a disposed adapter.
      await service.port.dispose();
      try {
        await resetPlatformPermissionPort();
      } on StateError {
        // The registry was already disposed: there is nothing left to
        // release.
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
      DataPermissionRepository(
        InMemoryPermissionDataSource(_store ??= InMemoryPermissionStore()),
      );

  PermissionScopeRepository get permissionScopes =>
      _permissionScopes ??
      DataPermissionScopeRepository(PermissionScopeRemoteDataSource());

  RoleRepository get roles =>
      _roles ??
      DataRoleRepository(
        InMemoryRoleDataSource(_store ??= InMemoryPermissionStore()),
      );

  RolePermissionRepository get rolePermissions =>
      _rolePermissions ??
      DataRolePermissionRepository(
        InMemoryRolePermissionDataSource(_store ??= InMemoryPermissionStore()),
      );

  UserPermissionRepository get userPermissions =>
      _userPermissions ??
      DataUserPermissionRepository(
        InMemoryUserPermissionDataSource(_store ??= InMemoryPermissionStore()),
      );

  UserRoleRepository get userRoles =>
      _userRoles ??
      DataUserRoleRepository(
        InMemoryUserRoleDataSource(_store ??= InMemoryPermissionStore()),
      );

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
      GrantPermissionToRoleUseCase(rolePermissions);

  GrantPermissionToUserUseCase get grantPermissionToUser =>
      GrantPermissionToUserUseCase(userPermissions);

  RevokePermissionFromUserUseCase get revokePermissionFromUser =>
      RevokePermissionFromUserUseCase(userPermissions);

  AssignRoleToUserUseCase get assignRoleToUser =>
      AssignRoleToUserUseCase(userRoles);

  RemoveRoleFromUserUseCase get removeRoleFromUser =>
      RemoveRoleFromUserUseCase(userRoles);
}
