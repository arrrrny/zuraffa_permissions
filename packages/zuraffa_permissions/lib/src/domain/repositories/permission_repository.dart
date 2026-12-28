import 'package:zuraffa_core/zuraffa_core.dart';

import '../entities/permission/permission.dart';
import '../query/entity_query.dart' as domain_query;

/// The application-facing persistence contract for [Permission] entities.
abstract class PermissionRepository {
  Future<Result<Permission, AppFailure>> get(
    domain_query.EntityQuery query,
    ZfaContext context,
  );
  Future<Result<List<Permission>, AppFailure>> getList(
    domain_query.EntityQuery query,
    ZfaContext context,
  );
  Future<Result<Permission, AppFailure>> create(
    Permission entity,
    ZfaContext context,
  );
}
