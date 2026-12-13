import 'package:zuraffa_core/zuraffa_core.dart';

import '../../entities/role/role.dart';
import '../../repositories/role_repository.dart';

/// Creates one [Role] aggregate.
class CreateRoleUseCase {
  CreateRoleUseCase(this._repository);

  final RoleRepository _repository;

  Future<Result<Role, AppFailure>> execute(Role params, ZfaContext context) =>
      _repository.create(params, context);
}
