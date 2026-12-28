import 'package:zuraffa_core/zuraffa_core.dart';

import '../../query/entity_query.dart' as domain_query;
import '../../repositories/role_permission_repository.dart';
import '../../repositories/user_permission_repository.dart';
import '../../repositories/user_role_repository.dart';

/// Access control query (FR-003): which user + permission to check.
class CheckPermissionParams {
  const CheckPermissionParams({
    required this.userId,
    required this.permissionId,
  });

  final String userId;
  final String permissionId;
}

/// Permission check (FR-003): whether [CheckPermissionParams.userId]
/// holds [CheckPermissionParams.permissionId] — directly or through any
/// assigned role. Pure use case over the permission store; no statics,
/// no Flutter.
class CheckPermissionUseCase {
  CheckPermissionUseCase(
    this._userPermissions,
    this._userRoles,
    this._rolePermissions,
  );

  final UserPermissionRepository _userPermissions;
  final UserRoleRepository _userRoles;
  final RolePermissionRepository _rolePermissions;

  Future<Result<bool, AppFailure>> execute(
    CheckPermissionParams params,
    ZfaContext context,
  ) async {
    context.throwIfCancelled();

    final directGrants = await _userPermissions.getList(
      domain_query.EntityQuery(
        params: {'userId': params.userId, 'permissionId': params.permissionId},
      ),
      context,
    );
    if (directGrants.isErr) return Err(directGrants.errorOrNull!);
    if (directGrants.valueOrNull!.isNotEmpty) return const Ok(true);

    final assignments = await _userRoles.getList(
      domain_query.EntityQuery(params: {'userId': params.userId}),
      context,
    );
    if (assignments.isErr) return Err(assignments.errorOrNull!);
    // One membership query per assignment: O(roles) round-trips. The
    // default store is in-memory, where that is free; a backed datasource
    // batch of role ids would age better if this ever becomes hot.
    for (final assignment in assignments.valueOrNull!) {
      final memberships = await _rolePermissions.getList(
        domain_query.EntityQuery(
          params: {
            'roleId': assignment.roleId,
            'permissionId': params.permissionId,
          },
        ),
        context,
      );
      if (memberships.isErr) return Err(memberships.errorOrNull!);
      if (memberships.valueOrNull!.isNotEmpty) return const Ok(true);
    }
    return const Ok(false);
  }
}
