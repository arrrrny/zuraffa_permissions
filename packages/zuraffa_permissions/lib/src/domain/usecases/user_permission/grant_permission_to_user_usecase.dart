import 'package:zuraffa_core/zuraffa_core.dart';

import '../../entities/user_permission/user_permission.dart';
import '../../repositories/permission_repository.dart';
import '../../repositories/user_permission_repository.dart';

/// Grants one permission directly to one user.
///
/// Rejects the grant with the referenced [Permission] store's `not_found`
/// error when [UserPermission.permissionId] does not exist, so no dangling
/// grant can be written (#65).
class GrantPermissionToUserUseCase {
  GrantPermissionToUserUseCase(this._repository, this._permissions);

  final UserPermissionRepository _repository;
  final PermissionRepository _permissions;

  Future<Result<UserPermission, AppFailure>> execute(
    UserPermission params,
    ZfaContext context,
  ) async {
    final existence = await _permissions.get(
      EntityQuery(params: {'id': params.permissionId}),
      context,
    );
    if (existence.isErr) return Err(existence.errorOrNull!);
    return _repository.create(params, context);
  }
}
