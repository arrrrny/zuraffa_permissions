import 'package:zuraffa_core/zuraffa_core.dart';

import '../entities/user_permission/user_permission.dart';
import '../query/entity_query.dart';

/// The application-facing persistence contract for [UserPermission] entities.
abstract class UserPermissionRepository {
  Future<Result<UserPermission, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  );
  Future<Result<List<UserPermission>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  );
  Future<Result<UserPermission, AppFailure>> create(
    UserPermission entity,
    ZfaContext context,
  );
  Future<Result<void, AppFailure>> delete(
    EntityQuery query,
    ZfaContext context,
  );
}
