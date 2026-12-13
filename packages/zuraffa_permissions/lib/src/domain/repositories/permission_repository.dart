import 'package:zuraffa_core/zuraffa_core.dart';

import '../entities/permission/permission.dart';
import '../query/entity_query.dart';

/// The application-facing persistence contract for [Permission] entities.
abstract class PermissionRepository {
  Future<Result<Permission, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  );
  Future<Result<List<Permission>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  );
  Future<Result<Permission, AppFailure>> create(
    Permission entity,
    ZfaContext context,
  );
}
