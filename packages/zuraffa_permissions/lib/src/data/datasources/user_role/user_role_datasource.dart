import 'package:zuraffa_core/zuraffa_core.dart';

import '../../../domain/entities/user_role/user_role.dart';
import '../../../domain/query/entity_query.dart';

/// The persistence contract for [UserRole] entities.
abstract class UserRoleDataSource {
  Future<Result<UserRole, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  );
  Future<Result<List<UserRole>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  );
  Future<Result<UserRole, AppFailure>> create(
    UserRole entity,
    ZfaContext context,
  );
  Future<Result<void, AppFailure>> delete(
    EntityQuery query,
    ZfaContext context,
  );
}
