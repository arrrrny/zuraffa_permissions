import 'package:zuraffa_core/zuraffa_core.dart';

import '../../entities/permission_scope/permission_scope.dart';
import '../../repositories/permission_scope_repository.dart';

/// Creates one [PermissionScope] aggregate.
class CreatePermissionScopeUseCase {
  CreatePermissionScopeUseCase(this._repository);

  final PermissionScopeRepository _repository;

  Future<Result<PermissionScope, AppFailure>> execute(
    PermissionScope params,
    ZfaContext context,
  ) => _repository.create(params, context);
}
