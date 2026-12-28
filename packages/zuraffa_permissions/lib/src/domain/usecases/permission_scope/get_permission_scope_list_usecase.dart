import 'package:zuraffa_core/zuraffa_core.dart';

import '../../entities/permission_scope/permission_scope.dart';
import '../../query/entity_query.dart' as domain_query;
import '../../repositories/permission_scope_repository.dart';

/// Lists [PermissionScope] aggregates matching the [domain_query.EntityQuery].
class GetPermissionScopeListUseCase {
  GetPermissionScopeListUseCase(this._repository);

  final PermissionScopeRepository _repository;

  Future<Result<List<PermissionScope>, AppFailure>> execute(
    domain_query.EntityQuery params,
    ZfaContext context,
  ) => _repository.getList(params, context);
}
