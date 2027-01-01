import 'package:zuraffa_core/zuraffa_core.dart';

import '../../entities/permission/permission.dart';
import '../../repositories/permission_repository.dart';
import '../../repositories/role_permission_repository.dart';
import '../../repositories/user_permission_repository.dart';
import '../../repositories/user_role_repository.dart';

/// Effective-permission query (FR-003): which user's permissions to
/// resolve.
class ListUserPermissionsParams {
  const ListUserPermissionsParams({required this.userId});

  final String userId;
}

/// Access control (FR-003): resolves a user's effective permissions by
/// merging direct grants with permissions inherited through assigned
/// roles, deduplicated by permission id.
///
/// A grant whose [Permission] entity no longer exists (a dangling grant —
/// the permission was deleted after the grant, or a backed datasource
/// wrote a stale row) is skipped instead of failing the whole query:
/// referential integrity is not this use case's contract, and one dangling
/// grant must not cost the user their other permissions. A repository-level
/// failure (anything other than the per-entity `not_found`) still fails the
/// query unchanged.
class ListUserPermissionsUseCase {
  ListUserPermissionsUseCase(
    this._userPermissions,
    this._userRoles,
    this._rolePermissions,
    this._permissions,
  );

  final UserPermissionRepository _userPermissions;
  final UserRoleRepository _userRoles;
  final RolePermissionRepository _rolePermissions;
  final PermissionRepository _permissions;

  Future<Result<List<Permission>, AppFailure>> execute(
    ListUserPermissionsParams params,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);

    final permissionIds = <String>{};

    final directGrants = await _userPermissions.getList(
      EntityQuery(params: {'userId': params.userId}),
      context,
    );
    if (directGrants.isErr) return Err(directGrants.errorOrNull!);
    permissionIds.addAll(directGrants.valueOrNull!.map((g) => g.permissionId));

    final assignments = await _userRoles.getList(
      EntityQuery(params: {'userId': params.userId}),
      context,
    );
    if (assignments.isErr) return Err(assignments.errorOrNull!);
    for (final assignment in assignments.valueOrNull!) {
      final memberships = await _rolePermissions.getList(
        EntityQuery(params: {'roleId': assignment.roleId}),
        context,
      );
      if (memberships.isErr) return Err(memberships.errorOrNull!);
      permissionIds.addAll(memberships.valueOrNull!.map((m) => m.permissionId));
    }

    final resolved = <Permission>[];
    for (final id in permissionIds) {
      final permission = await _permissions.get(
        EntityQuery(params: {'id': id}),
        context,
      );
      if (permission.isErr) {
        final failure = permission.errorOrNull!;
        // A dangling grant (the Permission entity is gone) is skipped; every
        // other repository failure still fails the query unchanged.
        if (failure.code == 'not_found') continue;
        return Err(failure);
      }
      resolved.add(permission.valueOrNull!);
    }
    return Ok(resolved);
  }
}
