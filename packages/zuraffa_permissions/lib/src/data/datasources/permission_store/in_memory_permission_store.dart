import 'dart:convert';

import 'package:zuraffa_core/zuraffa_core.dart';

import '../../../domain/entities/permission/permission.dart';
import '../../../domain/entities/permission_scope/permission_scope.dart';
import '../../../domain/entities/role/role.dart';
import '../../../domain/entities/role_permission/role_permission.dart';
import '../../../domain/entities/user_permission/user_permission.dart';
import '../../../domain/entities/user_role/user_role.dart';
import '../../../domain/repositories/permission_repository.dart';
import '../../../domain/repositories/permission_scope_repository.dart';
import '../../../domain/repositories/role_permission_repository.dart';
import '../../../domain/repositories/role_repository.dart';
import '../../../domain/repositories/user_permission_repository.dart';
import '../../../domain/repositories/user_role_repository.dart';

/// Pure-Dart in-memory permission store (FR-002): the shared state
/// behind the five in-memory datasource adapters, so the whole access
/// control layer — and every host app's permission logic — runs and
/// tests without a platform.
///
/// Wired by [PermissionsModule] as the default store; swap in backed
/// implementations of the same datasource contracts for production
/// persistence.
class InMemoryPermissionStore {
  final Map<String, Permission> permissions = {};
  final Map<String, Role> roles = {};
  final Map<String, UserPermission> userPermissions = {};
  final Map<String, UserRole> userRoles = {};
  final Map<String, RolePermission> rolePermissions = {};
  final Map<String, PermissionScope> permissionScopes = {};

  /// Removes every stored permission, role, grant, assignment, membership
  /// and permission scope (useful between tests).
  void clear() {
    permissions.clear();
    roles.clear();
    userPermissions.clear();
    userRoles.clear();
    rolePermissions.clear();
    permissionScopes.clear();
  }
}

/// Shared helpers for the in-memory datasource adapters.
class InMemoryStoreOps {
  static AppFailure notFound(String what) => AppFailure.notFound(
    message: 'No $what matches the query.',
    code: 'not_found',
  );

  static AppFailure duplicate(String what) => AppFailure.conflict(
    message: '$what already exists.',
    code: 'duplicate_id',
  );

  static AppFailure invalidQuery(String key) => AppFailure.unexpected(
    message: 'Query is missing the required "$key" parameter.',
    code: 'invalid_query',
  );

  static Result<String, AppFailure> require(EntityQuery query, String key) {
    final value = query.params[key];
    if (value is String && value.isNotEmpty) return Ok(value);
    return Err(invalidQuery(key));
  }

  static Result<String, AppFailure> keyOf(
    EntityQuery query,
    List<String> keys,
  ) {
    final parts = <String>[];
    for (final key in keys) {
      final value = require(query, key);
      if (value case Err<String, AppFailure>(:final failure)) {
        return Err(failure);
      }
      parts.add(value.getOrElse(() => ''));
    }
    return Ok(_compositeKey(parts));
  }

  /// Filters [source] by every entry of [query]'s params matched against
  /// [fields], then applies limit/offset.
  static List<T> filter<T>(
    Iterable<T> source,
    EntityQuery query,
    Map<String, Object?> Function(T) fields,
  ) {
    var result = source.where((item) {
      final map = fields(item);
      for (final entry in query.params.entries) {
        if (map[entry.key] != entry.value) return false;
      }
      return true;
    }).toList();
    final offset = query.offset;
    if (offset != null && offset > 0) {
      result = result.skip(offset).toList();
    }
    final limit = query.limit;
    if (limit != null && limit >= 0) {
      result = result.take(limit).toList();
    }
    return result;
  }
}

/// Injective encoding of a composite key: JSON-encoding the parts escapes
/// quotes and any separator characters inside a part, so two distinct
/// part-lists never encode to the same string. Private — no public API or
/// golden change.
String _compositeKey(List<String> parts) => jsonEncode(parts);

/// Validates that every key part is a non-empty string (the same rule as
/// [InMemoryStoreOps.require]) and returns them, or the first offending
/// field as [InMemoryStoreOps.invalidQuery]. Private — no public API change.
Result<List<String>, AppFailure> _validatedKeyParts(
  Map<String, Object?> parts,
) {
  final values = <String>[];
  for (final entry in parts.entries) {
    final value = entry.value;
    if (value is String && value.isNotEmpty) {
      values.add(value);
    } else {
      return Err(InMemoryStoreOps.invalidQuery(entry.key));
    }
  }
  return Ok(values);
}

/// In-memory [PermissionRepository]: permissions keyed by id.
class InMemoryPermissionDataSource implements PermissionRepository {
  InMemoryPermissionDataSource(this.store);

  final InMemoryPermissionStore store;

  @override
  Future<Result<Permission, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final id = InMemoryStoreOps.require(query, 'id');
    if (id case Err<String, AppFailure>(:final failure)) return Err(failure);
    final permission = store.permissions[id.valueOrNull];
    if (permission == null) return Err(InMemoryStoreOps.notFound('permission'));
    return Ok(permission);
  }

  @override
  Future<Result<List<Permission>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    return Ok(
      InMemoryStoreOps.filter<Permission>(
        store.permissions.values,
        query,
        (p) => {
          'id': p.id,
          'name': p.name,
          'description': p.description,
          'scopeId': p.scopeId,
        },
      ),
    );
  }

  @override
  Future<Result<Permission, AppFailure>> create(
    Permission permission,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    if (permission.id.isEmpty) {
      return Err(InMemoryStoreOps.invalidQuery('id'));
    }
    if (store.permissions.containsKey(permission.id)) {
      return Err(InMemoryStoreOps.duplicate('A permission "${permission.id}"'));
    }
    store.permissions[permission.id] = permission;
    return Ok(permission);
  }
}

/// In-memory [PermissionScopeRepository]: scopes keyed by id.
class InMemoryPermissionScopeDataSource implements PermissionScopeRepository {
  InMemoryPermissionScopeDataSource(this.store);

  final InMemoryPermissionStore store;

  @override
  Future<Result<PermissionScope, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final id = InMemoryStoreOps.require(query, 'id');
    if (id case Err<String, AppFailure>(:final failure)) return Err(failure);
    final scope = store.permissionScopes[id.valueOrNull];
    if (scope == null) {
      return Err(InMemoryStoreOps.notFound('permission scope'));
    }
    return Ok(scope);
  }

  @override
  Future<Result<List<PermissionScope>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    return Ok(
      InMemoryStoreOps.filter<PermissionScope>(
        store.permissionScopes.values,
        query,
        (s) => {
          'id': s.id,
          'name': s.name,
          'description': s.description,
          'platformGroup': s.platformGroup,
        },
      ),
    );
  }

  @override
  Future<Result<PermissionScope, AppFailure>> create(
    PermissionScope scope,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    if (scope.id.isEmpty) {
      return Err(InMemoryStoreOps.invalidQuery('id'));
    }
    if (store.permissionScopes.containsKey(scope.id)) {
      return Err(
        InMemoryStoreOps.duplicate('A permission scope "${scope.id}"'),
      );
    }
    store.permissionScopes[scope.id] = scope;
    return Ok(scope);
  }
}

/// In-memory [RoleRepository]: roles keyed by id.
class InMemoryRoleDataSource implements RoleRepository {
  InMemoryRoleDataSource(this.store);

  final InMemoryPermissionStore store;

  @override
  Future<Result<Role, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final id = InMemoryStoreOps.require(query, 'id');
    if (id case Err<String, AppFailure>(:final failure)) return Err(failure);
    final role = store.roles[id.valueOrNull];
    if (role == null) return Err(InMemoryStoreOps.notFound('role'));
    return Ok(role);
  }

  @override
  Future<Result<List<Role>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    return Ok(
      InMemoryStoreOps.filter<Role>(
        store.roles.values,
        query,
        (r) => {'id': r.id, 'name': r.name, 'description': r.description},
      ),
    );
  }

  @override
  Future<Result<Role, AppFailure>> create(Role role, ZfaContext context) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    if (role.id.isEmpty) {
      return Err(InMemoryStoreOps.invalidQuery('id'));
    }
    if (store.roles.containsKey(role.id)) {
      return Err(InMemoryStoreOps.duplicate('A role "${role.id}"'));
    }
    store.roles[role.id] = role;
    return Ok(role);
  }
}

/// In-memory [UserPermissionRepository]: direct user grants keyed by
/// the (userId, permissionId) pair.
class InMemoryUserPermissionDataSource implements UserPermissionRepository {
  InMemoryUserPermissionDataSource(this.store);

  final InMemoryPermissionStore store;

  @override
  Future<Result<UserPermission, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final key = InMemoryStoreOps.keyOf(query, ['userId', 'permissionId']);
    if (key case Err<String, AppFailure>(:final failure)) return Err(failure);
    final grant = store.userPermissions[key.valueOrNull];
    if (grant == null) {
      return Err(InMemoryStoreOps.notFound('user permission'));
    }
    return Ok(grant);
  }

  @override
  Future<Result<List<UserPermission>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    return Ok(
      InMemoryStoreOps.filter<UserPermission>(
        store.userPermissions.values,
        query,
        (g) => {
          'userId': g.userId,
          'permissionId': g.permissionId,
          'grantedAt': g.grantedAt,
        },
      ),
    );
  }

  @override
  Future<Result<UserPermission, AppFailure>> create(
    UserPermission userPermission,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final parts = _validatedKeyParts(<String, Object?>{
      'userId': userPermission.userId,
      'permissionId': userPermission.permissionId,
    });
    if (parts case Err<List<String>, AppFailure>(:final failure)) {
      return Err(failure);
    }
    final key = _compositeKey(parts.getOrElse(() => const <String>[]));
    if (store.userPermissions.containsKey(key)) {
      return Err(
        AppFailure.conflict(
          message:
              'User "${userPermission.userId}" already holds '
              '"${userPermission.permissionId}".',
          code: 'duplicate_grant',
        ),
      );
    }
    store.userPermissions[key] = userPermission;
    return Ok(userPermission);
  }

  @override
  Future<Result<void, AppFailure>> delete(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final key = InMemoryStoreOps.keyOf(query, ['userId', 'permissionId']);
    if (key case Err<String, AppFailure>(:final failure)) return Err(failure);
    if (store.userPermissions.remove(key.valueOrNull) == null) {
      return Err(InMemoryStoreOps.notFound('user permission'));
    }
    return const Ok(null);
  }
}

/// In-memory [UserRoleRepository]: role assignments keyed by the
/// (userId, roleId) pair.
class InMemoryUserRoleDataSource implements UserRoleRepository {
  InMemoryUserRoleDataSource(this.store);

  final InMemoryPermissionStore store;

  @override
  Future<Result<UserRole, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final key = InMemoryStoreOps.keyOf(query, ['userId', 'roleId']);
    if (key case Err<String, AppFailure>(:final failure)) return Err(failure);
    final assignment = store.userRoles[key.valueOrNull];
    if (assignment == null) return Err(InMemoryStoreOps.notFound('user role'));
    return Ok(assignment);
  }

  @override
  Future<Result<List<UserRole>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    return Ok(
      InMemoryStoreOps.filter<UserRole>(
        store.userRoles.values,
        query,
        (a) => {
          'userId': a.userId,
          'roleId': a.roleId,
          'assignedAt': a.assignedAt,
        },
      ),
    );
  }

  @override
  Future<Result<UserRole, AppFailure>> create(
    UserRole userRole,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final parts = _validatedKeyParts(<String, Object?>{
      'userId': userRole.userId,
      'roleId': userRole.roleId,
    });
    if (parts case Err<List<String>, AppFailure>(:final failure)) {
      return Err(failure);
    }
    final key = _compositeKey(parts.getOrElse(() => const <String>[]));
    if (store.userRoles.containsKey(key)) {
      return Err(
        AppFailure.conflict(
          message:
              'User "${userRole.userId}" already holds role '
              '"${userRole.roleId}".',
          code: 'duplicate_assignment',
        ),
      );
    }
    store.userRoles[key] = userRole;
    return Ok(userRole);
  }

  @override
  Future<Result<void, AppFailure>> delete(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final key = InMemoryStoreOps.keyOf(query, ['userId', 'roleId']);
    if (key case Err<String, AppFailure>(:final failure)) return Err(failure);
    if (store.userRoles.remove(key.valueOrNull) == null) {
      return Err(InMemoryStoreOps.notFound('user role'));
    }
    return const Ok(null);
  }
}

/// In-memory [RolePermissionRepository]: role → permission membership
/// keyed by the (roleId, permissionId) pair.
class InMemoryRolePermissionDataSource implements RolePermissionRepository {
  InMemoryRolePermissionDataSource(this.store);

  final InMemoryPermissionStore store;

  @override
  Future<Result<RolePermission, AppFailure>> get(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final key = InMemoryStoreOps.keyOf(query, ['roleId', 'permissionId']);
    if (key case Err<String, AppFailure>(:final failure)) return Err(failure);
    final membership = store.rolePermissions[key.valueOrNull];
    if (membership == null) {
      return Err(InMemoryStoreOps.notFound('role permission'));
    }
    return Ok(membership);
  }

  @override
  Future<Result<List<RolePermission>, AppFailure>> getList(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    return Ok(
      InMemoryStoreOps.filter<RolePermission>(
        store.rolePermissions.values,
        query,
        (m) => {'roleId': m.roleId, 'permissionId': m.permissionId},
      ),
    );
  }

  @override
  Future<Result<RolePermission, AppFailure>> create(
    RolePermission rolePermission,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final parts = _validatedKeyParts(<String, Object?>{
      'roleId': rolePermission.roleId,
      'permissionId': rolePermission.permissionId,
    });
    if (parts case Err<List<String>, AppFailure>(:final failure)) {
      return Err(failure);
    }
    final key = _compositeKey(parts.getOrElse(() => const <String>[]));
    if (store.rolePermissions.containsKey(key)) {
      return Err(
        AppFailure.conflict(
          message:
              'Role "${rolePermission.roleId}" already holds '
              '"${rolePermission.permissionId}".',
          code: 'duplicate_membership',
        ),
      );
    }
    store.rolePermissions[key] = rolePermission;
    return Ok(rolePermission);
  }

  @override
  Future<Result<void, AppFailure>> delete(
    EntityQuery query,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final key = InMemoryStoreOps.keyOf(query, ['roleId', 'permissionId']);
    if (key case Err<String, AppFailure>(:final failure)) return Err(failure);
    if (store.rolePermissions.remove(key.valueOrNull) == null) {
      return Err(InMemoryStoreOps.notFound('role permission'));
    }
    return const Ok(null);
  }
}
