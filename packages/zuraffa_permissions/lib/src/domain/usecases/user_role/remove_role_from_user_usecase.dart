import 'package:zuraffa_core/zuraffa_core.dart';

import '../../query/entity_query.dart' as domain_query;
import '../../repositories/user_role_repository.dart';

/// Role assignment query (FR-003): which user + role assignment to
/// remove.
class RemoveRoleParams {
  const RemoveRoleParams({required this.userId, required this.roleId});

  final String userId;
  final String roleId;
}

/// Role assignment (FR-003): removes a role from a user. Pure use case
/// over the permission store; no statics, no Flutter.
class RemoveRoleFromUserUseCase {
  RemoveRoleFromUserUseCase(this._repository);

  final UserRoleRepository _repository;

  Future<Result<void, AppFailure>> execute(
    RemoveRoleParams params,
    ZfaContext context,
  ) => _repository.delete(
    domain_query.EntityQuery(params: {'userId': params.userId, 'roleId': params.roleId}),
    context,
  );
}
