import 'package:zuraffa_core/zuraffa_core.dart';

import '../../entities/role_permission/role_permission.dart';
import '../../repositories/role_permission_repository.dart';

/// Places one permission inside one role.
class GrantPermissionToRoleUseCase {
  GrantPermissionToRoleUseCase(this._repository);

  final RolePermissionRepository _repository;

  Future<Result<RolePermission, AppFailure>> execute(
    RolePermission params,
    ZfaContext context,
  ) => _repository.create(params, context);
}
