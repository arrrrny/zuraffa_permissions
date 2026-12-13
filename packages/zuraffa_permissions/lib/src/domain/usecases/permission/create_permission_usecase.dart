import 'package:zuraffa_core/zuraffa_core.dart';

import '../../entities/permission/permission.dart';
import '../../repositories/permission_repository.dart';

/// Creates one [Permission] aggregate.
class CreatePermissionUseCase {
  CreatePermissionUseCase(this._repository);

  final PermissionRepository _repository;

  Future<Result<Permission, AppFailure>> execute(
    Permission params,
    ZfaContext context,
  ) => _repository.create(params, context);
}
