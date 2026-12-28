import 'package:zuraffa_core/zuraffa_core.dart';

import '../../../domain/entities/permission_scope/permission_scope.dart';
import '../../../domain/query/entity_query.dart' as domain_query;
import '../../../domain/repositories/permission_scope_repository.dart';

/// The remote persistence seam for [PermissionScope] entities.
///
/// This package ships the pure-Dart in-memory store; a host app supplies a
/// backed implementation of the same contract. Until one is wired, every
/// operation answers a typed `Err` instead of throwing.
class PermissionScopeRemoteDataSource implements PermissionScopeRepository {
  @override
  Future<Result<PermissionScope, AppFailure>> get(
    domain_query.EntityQuery query,
    ZfaContext context,
  ) async => Err(_unimplemented('get'));

  @override
  Future<Result<List<PermissionScope>, AppFailure>> getList(
    domain_query.EntityQuery query,
    ZfaContext context,
  ) async => Err(_unimplemented('getList'));

  @override
  Future<Result<PermissionScope, AppFailure>> create(
    PermissionScope entity,
    ZfaContext context,
  ) async => Err(_unimplemented('create'));

  static AppFailure _unimplemented(String op) => AppFailure.unexpected(
    message: 'Implement remote $op',
    code: 'unimplemented_remote',
  );
}
