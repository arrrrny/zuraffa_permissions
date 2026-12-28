import 'package:zuraffa_core/zuraffa_core.dart';

import '../../query/entity_query.dart' as domain_query;
import '../../repositories/user_permission_repository.dart';

/// Access control query (FR-003): which user + permission grant to
/// revoke.
class RevokePermissionParams {
  const RevokePermissionParams({
    required this.userId,
    required this.permissionId,
  });

  final String userId;
  final String permissionId;
}

/// Access control (FR-003): revokes a direct permission grant from a
/// user. Pure use case over the permission store; no statics, no
/// Flutter.
class RevokePermissionFromUserUseCase {
  RevokePermissionFromUserUseCase(this._repository);

  final UserPermissionRepository _repository;

  Future<Result<void, AppFailure>> execute(
    RevokePermissionParams params,
    ZfaContext context,
  ) => _repository.delete(
    domain_query.EntityQuery(
      params: {'userId': params.userId, 'permissionId': params.permissionId},
    ),
    context,
  );
}
