import 'package:zuraffa_core/zuraffa_core.dart';

import '../../../domain/entities/permission_scope/permission_scope.dart';
import '../../../domain/query/entity_query.dart';

/// The persistence contract for [PermissionScope] entities.
abstract class PermissionScopeDataSource {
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
