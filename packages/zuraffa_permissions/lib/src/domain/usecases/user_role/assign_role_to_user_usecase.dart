import 'package:zuraffa_core/zuraffa_core.dart';

import '../../entities/user_role/user_role.dart';
import '../../repositories/role_repository.dart';
import '../../repositories/user_role_repository.dart';

/// Assigns one role to one user.
///
/// Rejects the assignment with the referenced [Role] store's `not_found`
/// error when [UserRole.roleId] does not exist, so no dangling assignment can
/// be written (#65).
class AssignRoleToUserUseCase {
  AssignRoleToUserUseCase(this._repository, this._roles);

  final UserRoleRepository _repository;
  final RoleRepository _roles;

  Future<Result<UserRole, AppFailure>> execute(
    UserRole params,
    ZfaContext context,
  ) async {
    final existence = await _roles.get(
      EntityQuery(params: {'id': params.roleId}),
      context,
    );
    if (existence.isErr) return Err(existence.errorOrNull!);
    return _repository.create(params, context);
  }
}
