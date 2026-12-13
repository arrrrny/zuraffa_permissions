import 'package:zuraffa_core/zuraffa_core.dart';

import '../../domain/entities/user_role/user_role.dart';
import '../../domain/query/entity_query.dart';
import '../../domain/repositories/user_role_repository.dart';
import '../datasources/user_role/user_role_datasource.dart';

class DataUserRoleRepository implements UserRoleRepository {
  DataUserRoleRepository(this._dataSource);

  final UserRoleDataSource _dataSource;

  @override
  Future<Result<UserRole, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.get(query, context);

  @override
  Future<Result<List<UserRole>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.getList(query, context);

  @override
  Future<Result<UserRole, AppFailure>> create(
    UserRole entity,
    ZfaContext context,
  ) => _dataSource.create(entity, context);
  @override
  Future<Result<void, AppFailure>> delete(
    EntityQuery query,
    ZfaContext context,
  ) => _dataSource.delete(query, context);
}
