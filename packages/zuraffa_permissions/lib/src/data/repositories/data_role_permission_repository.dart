import 'package:zuraffa_core/zuraffa_core.dart';

import '../../domain/entities/role_permission/role_permission.dart';
import '../../domain/query/entity_query.dart';
import '../../domain/repositories/role_permission_repository.dart';
import '../datasources/role_permission/role_permission_datasource.dart';

class DataRolePermissionRepository implements RolePermissionRepository {
  DataRolePermissionRepository(this._dataSource);

  final RolePermissionDataSource _dataSource;

  @override
  Future<Result<RolePermission, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.get(query, context);

  @override
  Future<Result<List<RolePermission>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.getList(query, context);

  @override
  Future<Result<RolePermission, AppFailure>> create(
    RolePermission entity,
    ZfaContext context,
  ) => _dataSource.create(entity, context);
  @override
  Future<Result<void, AppFailure>> delete(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.delete(query, context);
}
