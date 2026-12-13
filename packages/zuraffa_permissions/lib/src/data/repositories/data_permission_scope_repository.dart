import 'package:zuraffa_core/zuraffa_core.dart';

import '../../domain/entities/permission_scope/permission_scope.dart';
import '../../domain/query/entity_query.dart';
import '../../domain/repositories/permission_scope_repository.dart';
import '../datasources/permission_scope/permission_scope_datasource.dart';

class DataPermissionScopeRepository implements PermissionScopeRepository {
  DataPermissionScopeRepository(this._dataSource);

  final PermissionScopeDataSource _dataSource;

  @override
  Future<Result<PermissionScope, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.get(query, context);

  @override
  Future<Result<List<PermissionScope>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.getList(query, context);

  @override
  Future<Result<PermissionScope, AppFailure>> create(
    PermissionScope entity,
    ZfaContext context,
  ) => _dataSource.create(entity, context);
}
