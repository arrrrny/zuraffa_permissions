import 'package:zuraffa_core/zuraffa_core.dart';

import '../entities/role_permission/role_permission.dart';
import '../query/entity_query.dart' as domain_query;

/// The application-facing persistence contract for [RolePermission] entities.
abstract class RolePermissionRepository {
  Future<Result<RolePermission, AppFailure>> get(
    domain_query.EntityQuery query,
    ZfaContext context,
  );
  Future<Result<List<RolePermission>, AppFailure>> getList(
    domain_query.EntityQuery query,
    ZfaContext context,
  );
  Future<Result<RolePermission, AppFailure>> create(
    RolePermission entity,
    ZfaContext context,
  );
  Future<Result<void, AppFailure>> delete(
    domain_query.EntityQuery query,
    ZfaContext context,
  );
}
