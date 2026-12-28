import 'package:zuraffa_core/zuraffa_core.dart';

import '../../entities/permission_scope/permission_scope.dart';
import '../../query/entity_query.dart' as domain_query;
import '../../repositories/permission_scope_repository.dart';

/// Fetches one [PermissionScope] by the [domain_query.EntityQuery] filters.
class GetPermissionScopeUseCase {
  GetPermissionScopeUseCase(this._repository);

  final PermissionScopeRepository _repository;

  Future<Result<PermissionScope, AppFailure>> execute(
    domain_query.EntityQuery params,
    ZfaContext context,
  ) => _repository.get(params, context);
}
