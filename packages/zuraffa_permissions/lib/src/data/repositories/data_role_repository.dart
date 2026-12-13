import 'package:zuraffa_core/zuraffa_core.dart';

import '../../domain/entities/role/role.dart';
import '../../domain/query/entity_query.dart';
import '../../domain/repositories/role_repository.dart';
import '../datasources/role/role_datasource.dart';

class DataRoleRepository implements RoleRepository {
  DataRoleRepository(this._dataSource);

  final RoleDataSource _dataSource;

  @override
  Future<Result<Role, AppFailure>> get(EntityQuery query, ZfaContext context) =>
      _dataSource.get(query, context);

  @override
  Future<Result<List<Role>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.getList(query, context);

  @override
  Future<Result<Role, AppFailure>> create(Role entity, ZfaContext context) =>
      _dataSource.create(entity, context);
}
