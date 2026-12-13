import 'package:zuraffa_core/zuraffa_core.dart';

import '../../../domain/entities/user_permission/user_permission.dart';
import '../../../domain/query/entity_query.dart';

/// The persistence contract for [UserPermission] entities.
abstract class UserPermissionDataSource {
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
