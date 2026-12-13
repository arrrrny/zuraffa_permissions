import 'package:zuraffa_core/zuraffa_core.dart';

import '../entities/permission_scope/permission_scope.dart';
import '../query/entity_query.dart';

/// The application-facing persistence contract for [PermissionScope] entities.
abstract class PermissionScopeRepository {
  Future<Result<PermissionScope, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  );
  Future<Result<List<PermissionScope>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  );
  Future<Result<PermissionScope, AppFailure>> create(
    PermissionScope entity,
    ZfaContext context,
  );
}
