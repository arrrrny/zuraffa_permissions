import 'package:zuraffa_core/zuraffa_core.dart';

import '../../../domain/entities/permission/permission.dart';
import '../../../domain/query/entity_query.dart';

/// The persistence contract for [Permission] entities.
abstract class PermissionDataSource {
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
