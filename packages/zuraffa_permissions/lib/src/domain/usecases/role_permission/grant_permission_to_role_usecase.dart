import 'package:zuraffa_core/zuraffa_core.dart';

import '../../entities/role_permission/role_permission.dart';
import '../../repositories/permission_repository.dart';
import '../../repositories/role_permission_repository.dart';
import '../../repositories/role_repository.dart';

/// Places one permission inside one role.
///
/// Rejects the grant with the referenced `Role`/`Permission` stores'
/// `not_found` errors when [RolePermission.roleId] or
/// [RolePermission.permissionId] does not exist, so no dangling grant can be
/// written (#65).
class GrantPermissionToRoleUseCase {
  GrantPermissionToRoleUseCase(
    this._repository,
    this._roles,
    this._permissions,
  );

  final RolePermissionRepository _repository;
  final RoleRepository _roles;
  final PermissionRepository _permissions;

  Future<Result<RolePermission, AppFailure>> execute(
    RolePermission params,
    ZfaContext context,
  ) async {
    final role = await _roles.get(
      EntityQuery(params: {'id': params.roleId}),
      context,
    );
    if (role.isErr) return Err(role.errorOrNull!);
    final permission = await _permissions.get(
      EntityQuery(params: {'id': params.permissionId}),
      context,
    );
    if (permission.isErr) return Err(permission.errorOrNull!);
    return _repository.create(params, context);
  }
}
