import 'package:zuraffa_core/zuraffa_core.dart';

import '../../entities/user_role/user_role.dart';
import '../../repositories/user_role_repository.dart';

/// Assigns one role to one user.
class AssignRoleToUserUseCase {
  AssignRoleToUserUseCase(this._repository);

  final UserRoleRepository _repository;

  Future<Result<UserRole, AppFailure>> execute(
    UserRole params,
    ZfaContext context,
  ) => _repository.create(params, context);
}
