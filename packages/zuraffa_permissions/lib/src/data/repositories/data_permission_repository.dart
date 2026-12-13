import 'package:zuraffa_core/zuraffa_core.dart';

import '../../domain/entities/permission/permission.dart';
import '../../domain/query/entity_query.dart';
import '../../domain/repositories/permission_repository.dart';
import '../datasources/permission/permission_datasource.dart';

class DataPermissionRepository implements PermissionRepository {
  DataPermissionRepository(this._dataSource);

  final PermissionDataSource _dataSource;

  @override
  Future<Result<Permission, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.get(query, context);

  @override
  Future<Result<List<Permission>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.getList(query, context);

  @override
  Future<Result<Permission, AppFailure>> create(
    Permission entity,
    ZfaContext context,
  ) => _dataSource.create(entity, context);
}
