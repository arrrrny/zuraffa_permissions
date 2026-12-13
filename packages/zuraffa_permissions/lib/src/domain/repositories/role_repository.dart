import 'package:zuraffa_core/zuraffa_core.dart';

import '../entities/role/role.dart';
import '../query/entity_query.dart';

/// The application-facing persistence contract for [Role] entities.
abstract class RoleRepository {
  Future<Result<Role, AppFailure>> get(EntityQuery query, ZfaContext context);
  Future<Result<List<Role>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  );
  Future<Result<Role, AppFailure>> create(Role entity, ZfaContext context);
}
