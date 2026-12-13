import 'package:zuraffa_core/zuraffa_core.dart';

import '../../../domain/entities/role/role.dart';
import '../../../domain/query/entity_query.dart';

/// The persistence contract for [Role] entities.
abstract class RoleDataSource {
  Future<Result<Role, AppFailure>> get(EntityQuery query, ZfaContext context);
  Future<Result<List<Role>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  );
  Future<Result<Role, AppFailure>> create(Role entity, ZfaContext context);
}
