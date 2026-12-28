import 'package:zuraffa_core/zuraffa_core.dart';

import '../entities/user_role/user_role.dart';
import '../query/entity_query.dart' as domain_query;

/// The application-facing persistence contract for [UserRole] entities.
abstract class UserRoleRepository {
  Future<Result<UserRole, AppFailure>> get(
    domain_query.EntityQuery query,
    ZfaContext context,
  );
  Future<Result<List<UserRole>, AppFailure>> getList(
    domain_query.EntityQuery query,
    ZfaContext context,
  );
  Future<Result<UserRole, AppFailure>> create(
    UserRole entity,
    ZfaContext context,
  );
  Future<Result<void, AppFailure>> delete(
    domain_query.EntityQuery query,
    ZfaContext context,
  );
}
