/// zuraffa_permissions — typed permission requests for the Zuraffa
/// ecosystem.
///
/// The permission layer every capability package builds on:
/// a [PermissionPort] (check/request/openSettings) over typed
/// [PermissionScope] entities, eleven built-in scopes, a
/// [PermissionScopeRegistry] for customs, and an in-memory default
/// adapter so permission logic is testable in pure Dart. Platform
/// adapters (zuraffa_permissions_android/ios/…) implement the port as
/// federated siblings.
///
/// Built on the Zuraffa v8 kernel (`zuraffa_core`): permission and role
/// domain objects are Zorphy entities, persistence flows through plain
/// datasources/repositories, business logic runs through use cases taking
/// a trailing `ZfaContext` and returning `Result<T, AppFailure>`, and
/// [PermissionsModule] is the composition unit (no service locator).
///
/// ```dart
/// final permissions = PermissionService();
/// final result = await permissions.request('camera', context);
/// if (result.valueOrNull?.status == PermissionStatus.permanentlyDenied) {
///   await permissions.openSettings(context);
/// }
/// ```
library;

export 'src/domain/permission/permission_port.dart';
export 'src/data/permission/in_memory_permission_adapter.dart';
export 'src/domain/entities/enums/permission_status.dart';
export 'src/domain/entities/permission_request_result/permission_request_result.dart';
export 'src/domain/entities/permission_scope/permission_scope.dart';
export 'src/domain/entities/scopes/built_in_permission_scopes.dart';
export 'src/domain/entities/permission/permission.dart';
export 'src/domain/entities/role/role.dart';
export 'src/domain/entities/user_permission/user_permission.dart';
export 'src/domain/entities/user_role/user_role.dart';
export 'src/domain/entities/role_permission/role_permission.dart';
export 'src/domain/query/entity_query.dart';
export 'src/domain/repositories/permission_repository.dart';
export 'src/domain/repositories/permission_scope_repository.dart';
export 'src/domain/repositories/role_repository.dart';
export 'src/domain/repositories/user_permission_repository.dart';
export 'src/domain/repositories/user_role_repository.dart';
export 'src/domain/repositories/role_permission_repository.dart';
export 'src/domain/usecases/permission/create_permission_usecase.dart';
export 'src/domain/usecases/permission_scope/create_permission_scope_usecase.dart';
export 'src/domain/usecases/permission_scope/get_permission_scope_list_usecase.dart';
export 'src/domain/usecases/permission_scope/get_permission_scope_usecase.dart';
export 'src/domain/usecases/role/create_role_usecase.dart';
export 'src/domain/usecases/role_permission/grant_permission_to_role_usecase.dart';
export 'src/domain/usecases/user_permission/grant_permission_to_user_usecase.dart';
export 'src/domain/usecases/user_permission/revoke_permission_from_user_usecase.dart';
export 'src/domain/usecases/user_role/assign_role_to_user_usecase.dart';
export 'src/domain/usecases/user_role/remove_role_from_user_usecase.dart';
export 'src/domain/usecases/access_control/check_permission_usecase.dart';
export 'src/domain/usecases/access_control/list_user_permissions_usecase.dart';
export 'src/data/datasources/permission_store/in_memory_permission_store.dart';
export 'src/data/datasources/permission/permission_datasource.dart';
export 'src/data/datasources/role/role_datasource.dart';
export 'src/data/datasources/role_permission/role_permission_datasource.dart';
export 'src/data/datasources/user_permission/user_permission_datasource.dart';
export 'src/data/datasources/user_role/user_role_datasource.dart';
export 'src/module/permissions_module.dart';
export 'src/permission_service.dart';
