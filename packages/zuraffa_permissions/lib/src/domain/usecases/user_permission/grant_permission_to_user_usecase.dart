import 'package:zuraffa_core/zuraffa_core.dart';

import '../../entities/user_permission/user_permission.dart';
import '../../repositories/user_permission_repository.dart';

/// Grants one permission directly to one user.
class GrantPermissionToUserUseCase {
  GrantPermissionToUserUseCase(this._repository);

  final UserPermissionRepository _repository;

  Future<Result<UserPermission, AppFailure>> execute(
    UserPermission params,
    ZfaContext context,
  ) => _repository.create(params, context);
}
