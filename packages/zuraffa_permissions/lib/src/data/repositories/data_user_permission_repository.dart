import 'package:zuraffa_core/zuraffa_core.dart';

import '../../domain/entities/user_permission/user_permission.dart';
import '../../domain/query/entity_query.dart';
import '../../domain/repositories/user_permission_repository.dart';
import '../datasources/user_permission/user_permission_datasource.dart';

class DataUserPermissionRepository implements UserPermissionRepository {
  DataUserPermissionRepository(this._dataSource);

  final UserPermissionDataSource _dataSource;

  @override
  Future<Result<UserPermission, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.get(query, context);

  @override
  Future<Result<List<UserPermission>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.getList(query, context);

  @override
  Future<Result<UserPermission, AppFailure>> create(
    UserPermission entity,
    ZfaContext context,
  ) => _dataSource.create(entity, context);
  @override
  Future<Result<void, AppFailure>> delete(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.delete(query, context);
}
