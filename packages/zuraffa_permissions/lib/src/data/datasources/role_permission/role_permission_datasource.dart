import 'package:zuraffa_core/zuraffa_core.dart';

import '../../../domain/entities/role_permission/role_permission.dart';
import '../../../domain/query/entity_query.dart';

/// The persistence contract for [RolePermission] entities.
abstract class RolePermissionDataSource {
  Future<Result<RolePermission, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  );
  Future<Result<List<RolePermission>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  );
  Future<Result<RolePermission, AppFailure>> create(
    RolePermission entity,
    ZfaContext context,
  );
  Future<Result<void, AppFailure>> delete(
    EntityQuery query,
    ZfaContext context,
  );
}
